-- ============================================================================
-- 007_revoke_anon_select.sql
-- У анонимного посетителя не остаётся доступа к пользовательским таблицам.
--
-- ЗАЧЕМ
--   Все RLS-политики написаны для TO authenticated, поэтому анонимный запрос
--   и так возвращал 0 строк. Но сама привилегия SELECT оставалась: любая
--   будущая политика, созданная без явного TO authenticated, открыла бы
--   анонимному посетителю данные учеников. Отзываем SELECT полностью —
--   модель становится однозначной: не аутентифицирован — нет доступа.
--
-- ПОСЛЕДСТВИЯ
--   - Данные не затрагиваются.
--   - Публичная лента и рейтинг требуют входа (как задано в ТЗ).
--   - Если позже понадобится публичная главная с чтением одобренных
--     публикаций, выдаётся точечный грант вместе с политикой:
--       GRANT SELECT ON public.media_posts TO anon;
--       CREATE POLICY ... FOR SELECT TO anon USING (status = 'approved');
-- ============================================================================

REVOKE SELECT ON public.profiles       FROM anon;
REVOKE SELECT ON public.user_progress  FROM anon;
REVOKE SELECT ON public.game_results   FROM anon;
REVOKE SELECT ON public.user_stats     FROM anon;
REVOKE SELECT ON public.media_posts    FROM anon;
REVOKE SELECT ON public.lesson_catalog FROM anon;
REVOKE SELECT ON public.game_catalog   FROM anon;
REVOKE SELECT ON public.xp_awards      FROM anon;
REVOKE SELECT ON public.moderators     FROM anon;
REVOKE SELECT ON public.student_works  FROM anon;
