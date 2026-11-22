-- ============================================================================
-- 006_harden_insert_privileges.sql
-- Дорезка привилегий, выявленная при проверке column_privileges ПОСЛЕ
-- применения 000–005. Без этого шага часть защиты держалась только на
-- триггерах, а табличные GRANT оставались открытыми.
--
-- НАЙДЕННЫЕ ПРОБЛЕМЫ (фактически, в живой базе)
--   1. media_posts: у authenticated оставался ТАБЛИЧНЫЙ INSERT, а триггер
--      проверял только UPDATE. Ученик мог вставить публикацию сразу со
--      status='approved' и подставленным moderated_by — то есть опубликовать
--      себя без модерации. Подтверждено тестом T8.
--   2. student_works: остались табличные TRUNCATE/TRIGGER/REFERENCES
--      (Supabase выдаёт их новым таблицам по умолчанию).
--   3. profiles: у authenticated был табличный DELETE.
--   4. anon: на всех таблицах оставались REFERENCES, TRIGGER и TRUNCATE.
--
-- ПОСЛЕДСТВИЯ
--   - Данные не удаляются и не изменяются.
--   - Триггер media_posts теперь срабатывает и на INSERT.
-- ============================================================================

-- --- 1. media_posts: только нужные колонки --------------------------------
REVOKE INSERT ON public.media_posts FROM authenticated;
GRANT INSERT (author_id, title, content, post_type)
  ON public.media_posts TO authenticated;

REVOKE UPDATE ON public.media_posts FROM authenticated;
GRANT UPDATE (title, content, post_type)
  ON public.media_posts TO authenticated;

-- Триггер теперь BEFORE INSERT OR UPDATE: статус новой публикации всегда
-- pending, moderated_* всегда NULL, автор всегда auth.uid().
DROP TRIGGER IF EXISTS trg_media_posts_author_edit ON public.media_posts;
CREATE TRIGGER trg_media_posts_author_edit
  BEFORE INSERT OR UPDATE ON public.media_posts
  FOR EACH ROW EXECUTE FUNCTION public.enforce_pending_on_author_edit();

-- --- 2. student_works: снять табличные привилегии по умолчанию -------------
REVOKE TRUNCATE, REFERENCES, TRIGGER ON public.student_works FROM anon, authenticated;
REVOKE INSERT, UPDATE ON public.student_works FROM anon;
REVOKE DELETE ON public.student_works FROM anon;

-- --- 3. profiles: DELETE клиенту не нужен ---------------------------------
REVOKE DELETE ON public.profiles FROM anon, authenticated;

-- --- 4. anon: снять REFERENCES, TRIGGER, TRUNCATE со всех таблиц ----------
REVOKE REFERENCES, TRIGGER ON public.profiles       FROM anon;
REVOKE REFERENCES, TRIGGER ON public.user_progress  FROM anon;
REVOKE REFERENCES, TRIGGER ON public.game_results   FROM anon;
REVOKE REFERENCES, TRIGGER ON public.user_stats     FROM anon;
REVOKE REFERENCES, TRIGGER ON public.media_posts    FROM anon;
REVOKE REFERENCES, TRIGGER ON public.lesson_catalog FROM anon;
REVOKE REFERENCES, TRIGGER ON public.game_catalog   FROM anon;
REVOKE REFERENCES, TRIGGER ON public.xp_awards      FROM anon;
REVOKE REFERENCES, TRIGGER ON public.moderators     FROM anon;

REVOKE TRUNCATE ON public.profiles       FROM anon;
REVOKE TRUNCATE ON public.user_progress  FROM anon;
REVOKE TRUNCATE ON public.game_results   FROM anon;
REVOKE TRUNCATE ON public.user_stats     FROM anon;
REVOKE TRUNCATE ON public.media_posts    FROM anon;
REVOKE TRUNCATE ON public.lesson_catalog FROM anon;
REVOKE TRUNCATE ON public.game_catalog   FROM anon;
REVOKE TRUNCATE ON public.xp_awards      FROM anon;
