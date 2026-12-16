import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const SUPABASE_URL = 'https://hdgcwazbnxacpggdbpcv.supabase.co';
const SUPABASE_ANON_KEY = 'sb_publishable_vVtBHtH9D_EnMi2YsYk01A_HOoxH9k9';

export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
});

export default supabase;