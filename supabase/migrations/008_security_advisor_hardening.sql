-- ============================================================================
-- 008_security_advisor_hardening.sql
-- Устранение замечаний Supabase security advisor.
--
-- ИСПРАВЛЕНО (проверено повторным запуском advisor)
--   1. function_search_path_mutable: set_updated_at и handle_new_user были
--      SECURITY DEFINER с изменяемым search_path. Оба переписаны с
--      SET search_path = public, pg_temp. Замечание снято.
--   2. Триггерные функции вызывались напрямую через /rest/v1/rpc/:
--      enforce_pending_on_author_edit, enforce_work_insert,
--      enforce_work_review_rules, handle_new_user. Снаружи они не нужны —
--      их вызывает PostgreSQL при вставке или изменении строки.
--      EXECUTE отозван у PUBLIC, anon и authenticated.
--   3. is_moderator() была доступна анонимному посетителю. EXECUTE отозван
--      у PUBLIC и anon.
--
-- ОСТАВЛЕНО НАМЕРЕННО
--   complete_lesson, record_game_result, ensure_profile, moderate_post,
--   review_student_work — это точки входа для клиента, они обязаны быть
--   доступны authenticated. Advisor продолжает их показывать как WARN:
--   это ожидаемо и не является проблемой.
--
--   is_moderator() остаётся у authenticated, потому что её вызывают
--   RLS-политики, а проверка EXECUTE выполняется от имени обратившегося
--   пользователя. Отзыв сломал бы все политики на media_posts,
--   student_works и xp_awards.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  INSERT INTO public.profiles (id, username, display_name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'username', 'user_' || substr(NEW.id::text, 1, 8)),
    COALESCE(NEW.raw_user_meta_data->>'display_name',
             NEW.raw_user_meta_data->>'full_name',
             NEW.email)
  )
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.user_stats (user_id)
  VALUES (NEW.id)
  ON CONFLICT (user_id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.enforce_pending_on_author_edit() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.enforce_work_insert()          FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.enforce_work_review_rules()    FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.handle_new_user()              FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.student_work_status_transition(TEXT, TEXT) FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.is_moderator() FROM PUBLIC, anon;
