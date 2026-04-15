-- ENABLE RLS ON ALL TABLES
ALTER TABLE public.users            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.groups           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_members    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.posts            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.likes            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.polls            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.votes            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.files            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.file_access_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leaders          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.news             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gallery          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_settings    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs    ENABLE ROW LEVEL SECURITY;

-- HELPER FUNCTIONS
CREATE OR REPLACE FUNCTION public.is_approved()
RETURNS BOOLEAN LANGUAGE sql SECURITY DEFINER AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid() AND status = 'approved'
  );
$$;

CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS BOOLEAN LANGUAGE sql SECURITY DEFINER AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = auth.uid() AND role = 'super_admin'
  );
$$;

CREATE OR REPLACE FUNCTION public.is_community_admin()
RETURNS BOOLEAN LANGUAGE sql SECURITY DEFINER AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = auth.uid()
    AND role IN ('super_admin','community_admin')
  );
$$;

-- USERS POLICIES
CREATE POLICY "users_select"
  ON public.users FOR SELECT
  USING (auth.uid() = id OR public.is_approved() OR public.is_super_admin());

CREATE POLICY "users_insert"
  ON public.users FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "users_update"
  ON public.users FOR UPDATE
  USING (auth.uid() = id OR public.is_super_admin());

CREATE POLICY "users_delete"
  ON public.users FOR DELETE
  USING (public.is_super_admin());

-- POSTS POLICIES
CREATE POLICY "posts_select"
  ON public.posts FOR SELECT
  USING (public.is_approved() AND deleted_at IS NULL);

CREATE POLICY "posts_insert"
  ON public.posts FOR INSERT
  WITH CHECK (public.is_approved() AND author_id = auth.uid());

CREATE POLICY "posts_update"
  ON public.posts FOR UPDATE
  USING (author_id = auth.uid() OR public.is_community_admin());

CREATE POLICY "posts_delete"
  ON public.posts FOR DELETE
  USING (author_id = auth.uid() OR public.is_community_admin());

-- COMMENTS POLICIES
CREATE POLICY "comments_select"
  ON public.comments FOR SELECT
  USING (public.is_approved() AND deleted_at IS NULL);

CREATE POLICY "comments_insert"
  ON public.comments FOR INSERT
  WITH CHECK (
    public.is_approved() AND
    author_id = auth.uid() AND
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND comment_enabled = TRUE
    )
  );

CREATE POLICY "comments_update"
  ON public.comments FOR UPDATE
  USING (author_id = auth.uid());

CREATE POLICY "comments_delete"
  ON public.comments FOR DELETE
  USING (author_id = auth.uid() OR public.is_community_admin());

-- MESSAGES POLICIES
CREATE POLICY "messages_select"
  ON public.messages FOR SELECT
  USING (
    public.is_approved() AND
    deleted_at IS NULL AND
    (sender_id = auth.uid() OR receiver_id = auth.uid() OR
      EXISTS (
        SELECT 1 FROM public.group_members
        WHERE group_id = messages.group_id
        AND user_id = auth.uid()
        AND status = 'approved'
      )
    )
  );

CREATE POLICY "messages_insert"
  ON public.messages FOR INSERT
  WITH CHECK (sender_id = auth.uid() AND public.is_approved());

-- PAYMENTS POLICIES
CREATE POLICY "payments_select"
  ON public.payments FOR SELECT
  USING (user_id = auth.uid() OR public.is_community_admin());

CREATE POLICY "payments_insert"
  ON public.payments FOR INSERT
  WITH CHECK (user_id = auth.uid() AND public.is_approved());

-- FILES POLICIES
CREATE POLICY "files_select"
  ON public.files FOR SELECT
  USING (public.is_approved() AND deleted_at IS NULL);

CREATE POLICY "files_insert"
  ON public.files FOR INSERT
  WITH CHECK (public.is_community_admin());

-- PUBLIC READ-ONLY TABLES
CREATE POLICY "leaders_read"     ON public.leaders     FOR SELECT USING (deleted_at IS NULL);
CREATE POLICY "news_read"        ON public.news        FOR SELECT USING (deleted_at IS NULL);
CREATE POLICY "gallery_read"     ON public.gallery     FOR SELECT USING (deleted_at IS NULL);
CREATE POLICY "settings_read"    ON public.site_settings FOR SELECT USING (TRUE);
CREATE POLICY "announce_read"    ON public.announcements FOR SELECT USING (active = TRUE);
CREATE POLICY "groups_read"      ON public.groups      FOR SELECT USING (deleted_at IS NULL);

-- CONTACT MESSAGES
CREATE POLICY "contact_insert"
  ON public.contact_messages FOR INSERT WITH CHECK (TRUE);

CREATE POLICY "contact_select"
  ON public.contact_messages FOR SELECT
  USING (public.is_community_admin());

-- ADMIN WRITE ACCESS
CREATE POLICY "admin_leaders"    ON public.leaders     FOR ALL USING (public.is_community_admin());
CREATE POLICY "admin_news"       ON public.news        FOR ALL USING (public.is_community_admin());
CREATE POLICY "admin_gallery"    ON public.gallery     FOR ALL USING (public.is_community_admin());
CREATE POLICY "admin_settings"   ON public.site_settings FOR ALL USING (public.is_super_admin());
CREATE POLICY "admin_announce"   ON public.announcements FOR ALL USING (public.is_community_admin());
CREATE POLICY "admin_groups"     ON public.groups      FOR ALL USING (public.is_super_admin());
CREATE POLICY "admin_roles"      ON public.user_roles  FOR ALL USING (public.is_community_admin());

-- ACTIVITY LOGS
CREATE POLICY "logs_insert"
  ON public.activity_logs FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

CREATE POLICY "logs_select"
  ON public.activity_logs FOR SELECT USING (public.is_super_admin());