"""Consulta pub.dev y OSV para las versiones resueltas por Dart."""

from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import hashlib
import io
import json
from pathlib import Path
import shutil
import subprocess
import tarfile
import urllib.request


def fetch(url, payload=None):
    data = None if payload is None else json.dumps(payload).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=data,
        headers={
            "User-Agent": "CampusFree-security-audit",
            "Content-Type": "application/json",
        },
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return response.read()


def read_package(package):
    name = package["name"]
    version = package["version"]
    base = "https://pub.dev/api/packages/" + name
    metadata = json.loads(fetch(base))
    resolved = next(
        (item for item in metadata["versions"] if item["version"] == version),
        None,
    )
    if resolved is None:
        raise ValueError("La versión resuelta no aparece en pub.dev: " + name)
    record = {
        "name": name,
        "version": version,
        "kind": package["kind"],
        "published": resolved["published"],
        "latest": metadata["latest"]["version"],
        "latest_published": metadata["latest"]["published"],
        "discontinued": metadata.get("isDiscontinued", False),
        "repository": resolved["pubspec"].get("repository"),
        "package_url": "https://pub.dev/packages/" + name,
        "metadata_url": base,
    }
    if package["kind"] in ("direct", "dev"):
        content = fetch(resolved["archive_url"])
        digest = hashlib.sha256(content).hexdigest()
        if digest != resolved["archive_sha256"]:
            raise ValueError("Checksum del paquete inesperado: " + name)
        with tarfile.open(fileobj=io.BytesIO(content), mode="r:gz") as archive:
            license_file = next(
                member for member in archive.getmembers()
                if member.isfile() and Path(member.name).name.upper() in
                ("LICENSE", "LICENSE.TXT", "LICENSE.MD")
            )
            license_text = archive.extractfile(license_file).read().decode("utf-8")
        license_name = "Revisión manual requerida"
        if "Permission is hereby granted, free of charge" in license_text:
            license_name = "MIT"
        elif "Neither the name" in license_text:
            license_name = "BSD-3-Clause"
        record["license"] = license_name
        record["archive_sha256"] = digest
    return record


def main():
    dart = shutil.which("dart")
    if dart is None:
        raise SystemExit("Se requiere Dart en PATH.")
    dependencies = json.loads(
        subprocess.check_output([dart, "pub", "deps", "--json"], text=True)
    )["packages"]
    hosted = [package for package in dependencies if package["source"] == "hosted"]
    queries = [
        {"package": {"ecosystem": "Pub", "name": item["name"]},
         "version": item["version"]}
        for item in hosted
    ]
    print("Consultando " + str(len(hosted)) + " versiones alojadas.", flush=True)
    with ThreadPoolExecutor(max_workers=6) as executor:
        packages = list(executor.map(read_package, hosted))
    result = json.loads(fetch("https://api.osv.dev/v1/querybatch", {"queries": queries}))
    if len(result["results"]) != len(packages):
        raise ValueError("Respuesta incompleta de OSV.")
    for index, response in enumerate(result["results"]):
        advisories = {item["id"] for item in response.get("vulns", [])}
        token = response.get("next_page_token")
        while token:
            page = json.loads(fetch(
                "https://api.osv.dev/v1/query",
                {**queries[index], "page_token": token},
            ))
            advisories.update(item["id"] for item in page.get("vulns", []))
            token = page.get("next_page_token")
        packages[index]["advisories"] = sorted(advisories)
    report = {
        "checked_at_utc": datetime.now(timezone.utc).isoformat(),
        "base_commit": subprocess.check_output(
            ["git", "rev-parse", "HEAD"], text=True
        ).strip(),
        "lockfile_sha256": hashlib.sha256(Path("pubspec.lock").read_bytes()).hexdigest(),
        "osv_endpoint": "https://api.osv.dev/v1/querybatch",
        "hosted_count": len(packages),
        "packages_with_advisories": sum(bool(p["advisories"]) for p in packages),
        "packages": packages,
        "sdk_packages": [p["name"] for p in dependencies if p["source"] == "sdk"],
        "limits": [
            "La consulta cubre avisos conocidos en OSV para las versiones exactas.",
            "Las fechas de publicación y la marca de discontinuación proceden de pub.dev.",
            "La existencia de una versión más reciente no implica una vulnerabilidad.",
            "El SDK se registra por separado y no se consulta como versión 0.0.0 en Pub.",
        ],
    }
    target = Path("evidencias/auditoria_dependencias.json")
    target.parent.mkdir(exist_ok=True)
    target.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print("Paquetes con avisos OSV: " + str(report["packages_with_advisories"]))
    for package in packages:
        if package["kind"] in ("direct", "dev") or package["advisories"]:
            print(package["name"], package["version"], package.get("license"),
                  package["published"], package["advisories"])


if __name__ == "__main__":
    main()
