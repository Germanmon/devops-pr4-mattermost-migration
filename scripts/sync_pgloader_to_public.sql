-- Transfers data staged by pgloader (schema "mattermost") into the native
-- Mattermost PostgreSQL schema ("public") with proper enum/boolean/jsonb/array casts.
SET session_replication_role = 'replica';

DO $$
DECLARE
    tbl RECORD;
    cols_dst TEXT;
    cols_src TEXT;
BEGIN
    FOR tbl IN
        SELECT t.table_name
        FROM information_schema.tables t
        WHERE t.table_schema = 'public'
          AND t.table_type = 'BASE TABLE'
          AND t.table_name NOT IN ('db_migrations', 'db_lock')
          AND EXISTS (
              SELECT 1 FROM information_schema.tables s
              WHERE s.table_schema = 'mattermost' AND s.table_name = t.table_name
          )
    LOOP
        SELECT
            string_agg(quote_ident(d.column_name), ', ' ORDER BY d.ordinal_position),
            string_agg(
                CASE
                    WHEN d.data_type = 'ARRAY'
                        THEN 'CASE WHEN ' || quote_ident(s.column_name) || ' IS NULL THEN NULL ELSE ARRAY(SELECT json_array_elements_text(' || quote_ident(s.column_name) || '::json))::' || d.udt_name || ' END'
                    WHEN d.data_type = 'boolean' AND s.data_type <> 'boolean'
                        THEN '(' || quote_ident(s.column_name) || '::int <> 0)'
                    WHEN d.data_type = 'jsonb' AND s.data_type <> 'jsonb'
                        THEN 'NULLIF(' || quote_ident(s.column_name) || '::text, '''')::jsonb'
                    WHEN d.data_type = 'USER-DEFINED'
                        THEN quote_ident(s.column_name) || '::text::' || quote_ident(d.udt_name)
                    WHEN d.data_type <> s.data_type
                        THEN quote_ident(s.column_name) || '::' || d.udt_name
                    ELSE quote_ident(s.column_name)
                END,
                ', ' ORDER BY d.ordinal_position
            )
        INTO cols_dst, cols_src
        FROM information_schema.columns d
        JOIN information_schema.columns s
          ON s.table_schema = 'mattermost'
         AND s.table_name = d.table_name
         AND s.column_name = d.column_name
        WHERE d.table_schema = 'public'
          AND d.table_name = tbl.table_name;

        IF cols_dst IS NOT NULL THEN
            EXECUTE format('TRUNCATE TABLE public.%I CASCADE', tbl.table_name);
            EXECUTE format(
                'INSERT INTO public.%I (%s) SELECT %s FROM mattermost.%I',
                tbl.table_name, cols_dst, cols_src, tbl.table_name
            );
        END IF;
    END LOOP;
END $$;

SET session_replication_role = 'origin';
DROP SCHEMA IF EXISTS mattermost CASCADE;
