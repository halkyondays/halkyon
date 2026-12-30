BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "feed_entry" (
    "id" bigserial PRIMARY KEY,
    "postId" bigint NOT NULL,
    "source" text NOT NULL,
    "activity" text,
    "at" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "feed_entry_pair_idx" ON "feed_entry" USING btree ("source", "postId");
CREATE INDEX "feed_entry_post_idx" ON "feed_entry" USING btree ("postId");
CREATE INDEX "feed_entry_at_idx" ON "feed_entry" USING btree ("at");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "feed_follow" (
    "id" bigserial PRIMARY KEY,
    "authUserId" uuid NOT NULL,
    "source" text NOT NULL,
    "host" text,
    "kind" text NOT NULL,
    "name" text NOT NULL,
    "displayName" text,
    "url" text,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "feed_follow_pair_idx" ON "feed_follow" USING btree ("authUserId", "source");
CREATE INDEX "feed_follow_source_idx" ON "feed_follow" USING btree ("source");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "feed_mute" (
    "id" bigserial PRIMARY KEY,
    "followId" bigint NOT NULL,
    "topic" text NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "feed_mute_pair_idx" ON "feed_mute" USING btree ("followId", "topic");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "feed_post" (
    "id" bigserial PRIMARY KEY,
    "uri" text NOT NULL,
    "questionId" uuid,
    "publishedStudysetId" bigint,
    "version" bigint,
    "remote" text,
    "host" text,
    "name" text,
    "displayName" text,
    "title" text,
    "body" text NOT NULL DEFAULT ''::text,
    "url" text,
    "link" text,
    "topics" text NOT NULL DEFAULT ''::text,
    "writtenAt" timestamp without time zone NOT NULL,
    "dueAt" timestamp without time zone,
    "attempts" bigint NOT NULL DEFAULT 0
);

-- Indexes
CREATE UNIQUE INDEX "feed_post_uri_idx" ON "feed_post" USING btree ("uri");
CREATE INDEX "feed_post_due_idx" ON "feed_post" USING btree ("dueAt");
CREATE INDEX "feed_post_host_idx" ON "feed_post" USING btree ("host");
CREATE INDEX "feed_post_question_idx" ON "feed_post" USING btree ("questionId");
CREATE INDEX "feed_post_published_idx" ON "feed_post" USING btree ("publishedStudysetId");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "feed_entry"
    ADD CONSTRAINT "feed_entry_fk_0"
    FOREIGN KEY("postId")
    REFERENCES "feed_post"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "feed_mute"
    ADD CONSTRAINT "feed_mute_fk_0"
    FOREIGN KEY("followId")
    REFERENCES "feed_follow"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "feed_post"
    ADD CONSTRAINT "feed_post_fk_0"
    FOREIGN KEY("questionId")
    REFERENCES "discussion_post"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "feed_post"
    ADD CONSTRAINT "feed_post_fk_1"
    FOREIGN KEY("publishedStudysetId")
    REFERENCES "published_studyset"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR halkyone_halkyon
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_halkyon', '20261230002359202-feed', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261230002359202-feed', "timestamp" = now();

--
-- MIGRATION VERSION FOR halkyone_base
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_base', '20261221005533522-passkeys', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261221005533522-passkeys', "timestamp" = now();

--
-- MIGRATION VERSION FOR halkyone_federation
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_federation', '20261229181949851-initial', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261229181949851-initial', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_offline_sync
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_offline_sync', '20261205012547539', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261205012547539', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();


COMMIT;
