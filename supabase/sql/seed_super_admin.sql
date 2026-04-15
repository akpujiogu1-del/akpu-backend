DO $$
DECLARE
  admin_id UUID := 'PASTE_UUID_HERE';
BEGIN
  INSERT INTO public.users (id, full_name, email, status, force_password_change)
  VALUES (admin_id, 'Super Administrator', 'admin@akpu.com.ng', 'approved', TRUE)
  ON CONFLICT (id) DO UPDATE SET status = 'approved', force_password_change = TRUE;

  INSERT INTO public.user_roles (user_id, role)
  VALUES (admin_id, 'super_admin')
  ON CONFLICT (user_id, role, scope_id) DO NOTHING;
END $$;