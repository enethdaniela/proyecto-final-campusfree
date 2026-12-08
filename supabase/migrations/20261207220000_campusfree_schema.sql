CREATE SCHEMA IF NOT EXISTS extensions;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE SCHEMA IF NOT EXISTS private;

CREATE OR REPLACE FUNCTION private.private_hash_uuid(p_uuid text)
RETURNS text
LANGUAGE sql
IMMUTABLE
STRICT
SET search_path = pg_catalog, extensions
AS $$
  SELECT encode(extensions.digest(p_uuid, 'sha256'), 'hex');
$$;

REVOKE ALL ON FUNCTION private.private_hash_uuid(text)
  FROM PUBLIC, anon, authenticated;

CREATE TABLE public.groups (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre text NOT NULL CHECK (char_length(btrim(nombre)) BETWEEN 1 AND 80),
  codigo_invitacion text NOT NULL UNIQUE
    CHECK (codigo_invitacion = upper(codigo_invitacion))
);

CREATE TABLE public.participants (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  grupo_id uuid NOT NULL REFERENCES public.groups (id) ON DELETE CASCADE,
  alias text NOT NULL CHECK (char_length(btrim(alias)) BETWEEN 1 AND 40),
  session_hash text NOT NULL CHECK (session_hash ~ '^[0-9a-f]{64}$'),
  horario_confirmado boolean NOT NULL DEFAULT false,
  CONSTRAINT participants_grupo_alias_unique UNIQUE (grupo_id, alias),
  CONSTRAINT participants_grupo_id_unique UNIQUE (grupo_id, id)
);

CREATE TABLE public.time_blocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  grupo_id uuid NOT NULL,
  participante_id uuid NOT NULL,
  dia smallint NOT NULL CHECK (dia BETWEEN 1 AND 7),
  inicio integer NOT NULL CHECK (inicio BETWEEN 0 AND 1439),
  fin integer NOT NULL CHECK (fin BETWEEN 0 AND 1440),
  CONSTRAINT time_blocks_positive_duration CHECK (inicio <> fin),
  CONSTRAINT time_blocks_participant_group_fk
    FOREIGN KEY (grupo_id, participante_id)
    REFERENCES public.participants (grupo_id, id) ON DELETE CASCADE
);

CREATE TABLE public.proposals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  grupo_id uuid NOT NULL REFERENCES public.groups (id) ON DELETE CASCADE,
  creador_id uuid NOT NULL,
  dia smallint NOT NULL CHECK (dia BETWEEN 1 AND 7),
  inicio integer NOT NULL CHECK (inicio BETWEEN 0 AND 1439),
  fin integer NOT NULL CHECK (fin BETWEEN 0 AND 1440),
  lugar text NOT NULL DEFAULT 'Por definir'
    CHECK (char_length(lugar) BETWEEN 1 AND 60),
  estado text NOT NULL DEFAULT 'pendiente'
    CHECK (estado IN ('pendiente', 'confirmada')),
  confirmado_por_id uuid,
  CONSTRAINT proposals_positive_duration CHECK (fin - inicio >= 30),
  CONSTRAINT proposals_creator_group_fk
    FOREIGN KEY (grupo_id, creador_id)
    REFERENCES public.participants (grupo_id, id),
  CONSTRAINT proposals_confirmer_group_fk
    FOREIGN KEY (grupo_id, confirmado_por_id)
    REFERENCES public.participants (grupo_id, id),
  CONSTRAINT proposals_confirmation_state CHECK (
    (estado = 'pendiente' AND confirmado_por_id IS NULL)
    OR
    (estado = 'confirmada' AND confirmado_por_id IS NOT NULL
      AND confirmado_por_id <> creador_id)
  )
);

CREATE INDEX time_blocks_group_day_idx
  ON public.time_blocks (grupo_id, dia);
CREATE INDEX proposals_group_idx
  ON public.proposals (grupo_id, dia, inicio);

ALTER TABLE public.groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.time_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.proposals ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.groups FROM anon, authenticated;
REVOKE ALL ON TABLE public.participants FROM anon, authenticated;
REVOKE ALL ON TABLE public.time_blocks FROM anon, authenticated;
REVOKE ALL ON TABLE public.proposals FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public.crear_grupo_con_creador(
  p_nombre text,
  p_alias text,
  p_uuid_sesion text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_grupo public.groups%ROWTYPE;
  v_participante public.participants%ROWTYPE;
  v_codigo text;
BEGIN
  IF p_nombre IS NULL OR char_length(btrim(p_nombre)) NOT BETWEEN 1 AND 80 THEN
    RAISE EXCEPTION 'El nombre del grupo debe tener entre 1 y 80 caracteres.';
  END IF;
  IF p_alias IS NULL OR char_length(btrim(p_alias)) NOT BETWEEN 1 AND 40 THEN
    RAISE EXCEPTION 'El alias debe tener entre 1 y 40 caracteres.';
  END IF;
  IF p_uuid_sesion IS NULL OR p_uuid_sesion !~*
      '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' THEN
    RAISE EXCEPTION 'La sesión local no es válida.';
  END IF;

  LOOP
    v_codigo := upper(
      substr(encode(extensions.gen_random_bytes(5), 'hex'), 1, 8)
    );
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.groups g WHERE g.codigo_invitacion = v_codigo
    );
  END LOOP;

  INSERT INTO public.groups (nombre, codigo_invitacion)
    VALUES (btrim(p_nombre), v_codigo)
    RETURNING * INTO v_grupo;
  INSERT INTO public.participants (grupo_id, alias, session_hash)
    VALUES (
      v_grupo.id,
      btrim(p_alias),
      private.private_hash_uuid(p_uuid_sesion)
    )
    RETURNING * INTO v_participante;

  RETURN jsonb_build_object(
    'grupo', jsonb_build_object(
      'id', v_grupo.id,
      'nombre', v_grupo.nombre,
      'codigo_invitacion', v_grupo.codigo_invitacion
    ),
    'usuario', jsonb_build_object(
      'id', v_participante.id,
      'grupo_id', v_participante.grupo_id,
      'alias', v_participante.alias
    )
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.unirse_grupo(
  p_codigo_invitacion text,
  p_alias text,
  p_uuid_sesion text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_grupo public.groups%ROWTYPE;
  v_participante public.participants%ROWTYPE;
BEGIN
  IF p_alias IS NULL OR char_length(btrim(p_alias)) NOT BETWEEN 1 AND 40 THEN
    RAISE EXCEPTION 'El alias debe tener entre 1 y 40 caracteres.';
  END IF;
  IF p_uuid_sesion IS NULL OR p_uuid_sesion !~*
      '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' THEN
    RAISE EXCEPTION 'La sesión local no es válida.';
  END IF;
  SELECT * INTO v_grupo
    FROM public.groups
    WHERE codigo_invitacion = upper(btrim(p_codigo_invitacion));
  IF NOT FOUND THEN
    RAISE EXCEPTION 'No se encontró un grupo con ese código.';
  END IF;
  PERFORM 1 FROM public.groups WHERE id = v_grupo.id FOR UPDATE;

  BEGIN
    INSERT INTO public.participants (grupo_id, alias, session_hash)
      VALUES (
        v_grupo.id,
        btrim(p_alias),
        private.private_hash_uuid(p_uuid_sesion)
      )
      RETURNING * INTO v_participante;
  EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'Ese alias ya pertenece a una persona del grupo.';
  END;

  RETURN jsonb_build_object(
    'grupo', jsonb_build_object(
      'id', v_grupo.id,
      'nombre', v_grupo.nombre,
      'codigo_invitacion', v_grupo.codigo_invitacion
    ),
    'usuario', jsonb_build_object(
      'id', v_participante.id,
      'grupo_id', v_participante.grupo_id,
      'alias', v_participante.alias
    )
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.agregar_bloque(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text,
  p_dia smallint,
  p_inicio integer,
  p_fin integer
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_bloque public.time_blocks%ROWTYPE;
BEGIN
  PERFORM 1 FROM public.groups WHERE id = p_grupo_id FOR UPDATE;
  IF NOT EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion)
  ) THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  IF p_inicio NOT BETWEEN 0 AND 1439 OR p_fin NOT BETWEEN 0 AND 1440
      OR p_inicio = p_fin OR p_dia NOT BETWEEN 1 AND 7 THEN
    RAISE EXCEPTION 'El bloque horario no es válido.';
  END IF;
  INSERT INTO public.time_blocks (
    grupo_id, participante_id, dia, inicio, fin
  ) VALUES (
    p_grupo_id, p_participante_id, p_dia, p_inicio, p_fin
  ) RETURNING * INTO v_bloque;
  RETURN jsonb_build_object(
    'id', v_bloque.id, 'grupo_id', v_bloque.grupo_id,
    'participante_id', v_bloque.participante_id, 'dia', v_bloque.dia,
    'inicio', v_bloque.inicio, 'fin', v_bloque.fin
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.editar_bloque(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text,
  p_bloque_id uuid,
  p_dia smallint,
  p_inicio integer,
  p_fin integer
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_bloque public.time_blocks%ROWTYPE;
BEGIN
  PERFORM 1 FROM public.groups WHERE id = p_grupo_id FOR UPDATE;
  IF NOT EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion)
  ) THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  IF p_inicio NOT BETWEEN 0 AND 1439 OR p_fin NOT BETWEEN 0 AND 1440
      OR p_inicio = p_fin OR p_dia NOT BETWEEN 1 AND 7 THEN
    RAISE EXCEPTION 'El bloque horario no es válido.';
  END IF;
  UPDATE public.time_blocks
    SET dia = p_dia, inicio = p_inicio, fin = p_fin
    WHERE id = p_bloque_id AND grupo_id = p_grupo_id
      AND participante_id = p_participante_id
    RETURNING * INTO v_bloque;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'No se encontró el bloque de este integrante.';
  END IF;
  RETURN jsonb_build_object(
    'id', v_bloque.id, 'grupo_id', v_bloque.grupo_id,
    'participante_id', v_bloque.participante_id, 'dia', v_bloque.dia,
    'inicio', v_bloque.inicio, 'fin', v_bloque.fin
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.eliminar_bloque(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text,
  p_bloque_id uuid
) RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
BEGIN
  PERFORM 1 FROM public.groups WHERE id = p_grupo_id FOR UPDATE;
  IF NOT EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion)
  ) THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  DELETE FROM public.time_blocks
    WHERE id = p_bloque_id AND grupo_id = p_grupo_id
      AND participante_id = p_participante_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'No se encontró el bloque de este integrante.';
  END IF;
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.confirmar_horario(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_horario jsonb;
BEGIN
  PERFORM 1 FROM public.groups WHERE id = p_grupo_id FOR UPDATE;
  UPDATE public.participants p
    SET horario_confirmado = true
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;

  SELECT jsonb_build_object(
    'grupo_id', p.grupo_id,
    'participante_id', p.id,
    'confirmado', p.horario_confirmado,
    'bloques', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', b.id, 'grupo_id', b.grupo_id,
        'participante_id', b.participante_id, 'dia', b.dia,
        'inicio', b.inicio, 'fin', b.fin
      ) ORDER BY b.dia, b.inicio)
      FROM public.time_blocks b
      WHERE b.grupo_id = p.grupo_id AND b.participante_id = p.id
    ), '[]'::jsonb)
  ) INTO v_horario
  FROM public.participants p
  WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id;
  RETURN v_horario;
END;
$$;

CREATE OR REPLACE FUNCTION public.crear_propuesta(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text,
  p_dia smallint,
  p_inicio integer,
  p_fin integer,
  p_lugar text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_participante public.participants%ROWTYPE;
  v_propuesta public.proposals%ROWTYPE;
  v_lugar text;
  v_ocupado boolean;
BEGIN
  PERFORM 1 FROM public.groups WHERE id = p_grupo_id FOR UPDATE;
  SELECT * INTO v_participante
    FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  IF p_dia NOT BETWEEN 1 AND 7 OR p_inicio NOT BETWEEN 0 AND 1439
      OR p_fin NOT BETWEEN 0 AND 1440 OR p_fin - p_inicio < 30 THEN
    RAISE EXCEPTION 'El encuentro debe durar al menos 30 minutos del mismo día.';
  END IF;
  v_lugar := COALESCE(NULLIF(btrim(p_lugar), ''), 'Por definir');
  IF char_length(v_lugar) > 60 THEN
    RAISE EXCEPTION 'El lugar admite hasta 60 caracteres.';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.grupo_id = p_grupo_id AND NOT p.horario_confirmado
  ) THEN
    RAISE EXCEPTION 'Todos los integrantes deben confirmar su horario.';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.time_blocks b
    WHERE b.grupo_id = p_grupo_id
      AND (
        (
          b.dia = p_dia
          AND (
            (b.fin > b.inicio AND b.inicio < p_fin AND b.fin > p_inicio)
            OR
            (b.fin < b.inicio AND b.inicio < p_fin AND 1440 > p_inicio)
          )
        )
        OR
        (
          ((b.dia % 7) + 1) = p_dia
          AND b.fin < b.inicio
          AND b.fin > p_inicio
          AND 0 < p_fin
        )
      )
  ) INTO v_ocupado;
  IF v_ocupado THEN
    RAISE EXCEPTION 'El encuentro no cabe en un hueco libre común.';
  END IF;

  INSERT INTO public.proposals (
    grupo_id, creador_id, dia, inicio, fin, lugar
  ) VALUES (
    p_grupo_id, p_participante_id, p_dia, p_inicio, p_fin, v_lugar
  ) RETURNING * INTO v_propuesta;
  RETURN jsonb_build_object(
    'id', v_propuesta.id,
    'grupo_id', v_propuesta.grupo_id,
    'creador_id', v_propuesta.creador_id,
    'alias_creador', v_participante.alias,
    'dia', v_propuesta.dia,
    'inicio', v_propuesta.inicio,
    'fin', v_propuesta.fin,
    'lugar', v_propuesta.lugar,
    'estado', v_propuesta.estado,
    'confirmado_por_id', v_propuesta.confirmado_por_id,
    'confirmado_por', NULL
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.confirmar_propuesta(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text,
  p_propuesta_id uuid
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_participante public.participants%ROWTYPE;
  v_propuesta public.proposals%ROWTYPE;
  v_alias_creador text;
  v_alias_confirmador text;
BEGIN
  PERFORM 1 FROM public.groups WHERE id = p_grupo_id FOR UPDATE;
  SELECT * INTO v_participante
    FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;

  SELECT pr.*
    INTO v_propuesta
    FROM public.proposals pr
    WHERE pr.id = p_propuesta_id AND pr.grupo_id = p_grupo_id
    FOR UPDATE OF pr;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'No se encontró la propuesta en este grupo.';
  END IF;
  SELECT creator.alias, confirmer.alias
    INTO v_alias_creador, v_alias_confirmador
    FROM public.participants creator
    LEFT JOIN public.participants confirmer
      ON confirmer.id = v_propuesta.confirmado_por_id
      AND confirmer.grupo_id = v_propuesta.grupo_id
    WHERE creator.id = v_propuesta.creador_id
      AND creator.grupo_id = v_propuesta.grupo_id;
  IF v_propuesta.creador_id = p_participante_id THEN
    RAISE EXCEPTION 'Quien creó la propuesta no puede confirmarla.';
  END IF;

  IF v_propuesta.estado = 'pendiente' THEN
    UPDATE public.proposals
      SET estado = 'confirmada', confirmado_por_id = p_participante_id
      WHERE id = p_propuesta_id AND grupo_id = p_grupo_id
      RETURNING * INTO v_propuesta;
    v_alias_confirmador := v_participante.alias;
  END IF;

  RETURN jsonb_build_object(
    'id', v_propuesta.id,
    'grupo_id', v_propuesta.grupo_id,
    'creador_id', v_propuesta.creador_id,
    'alias_creador', v_alias_creador,
    'dia', v_propuesta.dia,
    'inicio', v_propuesta.inicio,
    'fin', v_propuesta.fin,
    'lugar', v_propuesta.lugar,
    'estado', v_propuesta.estado,
    'confirmado_por_id', v_propuesta.confirmado_por_id,
    'confirmado_por', v_alias_confirmador
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.obtener_grupo(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
DECLARE
  v_grupo public.groups%ROWTYPE;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion)
  ) THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  SELECT * INTO v_grupo FROM public.groups g WHERE g.id = p_grupo_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'No se encontró el grupo.';
  END IF;
  RETURN jsonb_build_object(
    'id', v_grupo.id,
    'nombre', v_grupo.nombre,
    'codigo_invitacion', v_grupo.codigo_invitacion
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.listar_integrantes(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion)
  ) THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  RETURN COALESCE((
    SELECT jsonb_agg(jsonb_build_object(
      'id', p.id, 'grupo_id', p.grupo_id, 'alias', p.alias,
      'confirmado', p.horario_confirmado
    ) ORDER BY p.alias)
    FROM public.participants p WHERE p.grupo_id = p_grupo_id
  ), '[]'::jsonb);
END;
$$;

CREATE OR REPLACE FUNCTION public.obtener_horarios(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion)
  ) THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  RETURN COALESCE((
    SELECT jsonb_agg(jsonb_build_object(
      'grupo_id', p.grupo_id,
      'participante_id', p.id,
      'confirmado', p.horario_confirmado,
      'bloques', COALESCE((
        SELECT jsonb_agg(jsonb_build_object(
          'id', b.id, 'grupo_id', b.grupo_id,
          'participante_id', b.participante_id, 'dia', b.dia,
          'inicio', b.inicio, 'fin', b.fin
        ) ORDER BY b.dia, b.inicio)
        FROM public.time_blocks b
        WHERE b.grupo_id = p.grupo_id AND b.participante_id = p.id
      ), '[]'::jsonb)
    ) ORDER BY p.alias)
    FROM public.participants p WHERE p.grupo_id = p_grupo_id
  ), '[]'::jsonb);
END;
$$;

CREATE OR REPLACE FUNCTION public.listar_propuestas(
  p_grupo_id uuid,
  p_participante_id uuid,
  p_uuid_sesion text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, extensions, public
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.participants p
    WHERE p.id = p_participante_id AND p.grupo_id = p_grupo_id
      AND p.session_hash = private.private_hash_uuid(p_uuid_sesion)
  ) THEN
    RAISE EXCEPTION 'La sesión no pertenece a este integrante.';
  END IF;
  RETURN COALESCE((
    SELECT jsonb_agg(jsonb_build_object(
      'id', pr.id,
      'grupo_id', pr.grupo_id,
      'creador_id', pr.creador_id,
      'alias_creador', creator.alias,
      'dia', pr.dia,
      'inicio', pr.inicio,
      'fin', pr.fin,
      'lugar', pr.lugar,
      'estado', pr.estado,
      'confirmado_por_id', pr.confirmado_por_id,
      'confirmado_por', confirmer.alias
    ) ORDER BY pr.dia, pr.inicio)
    FROM public.proposals pr
    JOIN public.participants creator
      ON creator.id = pr.creador_id AND creator.grupo_id = pr.grupo_id
    LEFT JOIN public.participants confirmer
      ON confirmer.id = pr.confirmado_por_id AND confirmer.grupo_id = pr.grupo_id
    WHERE pr.grupo_id = p_grupo_id
  ), '[]'::jsonb);
END;
$$;

REVOKE EXECUTE ON FUNCTION public.crear_grupo_con_creador(text, text, text)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.unirse_grupo(text, text, text)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.agregar_bloque(uuid, uuid, text, smallint, integer, integer)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.editar_bloque(uuid, uuid, text, uuid, smallint, integer, integer)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.eliminar_bloque(uuid, uuid, text, uuid)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.confirmar_horario(uuid, uuid, text)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.crear_propuesta(uuid, uuid, text, smallint, integer, integer, text)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.confirmar_propuesta(uuid, uuid, text, uuid)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.obtener_grupo(uuid, uuid, text)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.listar_integrantes(uuid, uuid, text)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.obtener_horarios(uuid, uuid, text)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.listar_propuestas(uuid, uuid, text)
  FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.crear_grupo_con_creador(text, text, text)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.unirse_grupo(text, text, text)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.agregar_bloque(uuid, uuid, text, smallint, integer, integer)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.editar_bloque(uuid, uuid, text, uuid, smallint, integer, integer)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.eliminar_bloque(uuid, uuid, text, uuid)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.confirmar_horario(uuid, uuid, text)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.crear_propuesta(uuid, uuid, text, smallint, integer, integer, text)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.confirmar_propuesta(uuid, uuid, text, uuid)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.obtener_grupo(uuid, uuid, text)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.listar_integrantes(uuid, uuid, text)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.obtener_horarios(uuid, uuid, text)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.listar_propuestas(uuid, uuid, text)
  TO anon, authenticated;
