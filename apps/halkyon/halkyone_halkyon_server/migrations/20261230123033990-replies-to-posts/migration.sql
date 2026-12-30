BEGIN;

--
-- ACTION ALTER TABLE
--
CREATE INDEX "fediverse_reply_object_idx" ON "fediverse_reply" USING btree ("object");
--
-- ACTION CREATE TABLE
--
CREATE TABLE "feed_comment" (
    "id" bigserial PRIMARY KEY,
    "postId" bigint NOT NULL,
    "uri" text NOT NULL,
    "inReplyTo" text,
    "remote" text,
    "host" text,
    "name" text,
    "displayName" text,
    "body" text NOT NULL DEFAULT ''::text,
    "url" text,
    "writtenAt" timestamp without time zone NOT NULL,
    "askedAt" timestamp without time zone
);

-- Indexes
CREATE UNIQUE INDEX "feed_comment_uri_idx" ON "feed_comment" USING btree ("uri");
CREATE INDEX "feed_comment_post_idx" ON "feed_comment" USING btree ("postId");
CREATE INDEX "feed_comment_remote_idx" ON "feed_comment" USING btree ("remote");
CREATE INDEX "feed_comment_host_idx" ON "feed_comment" USING btree ("host");

--
-- ACTION ALTER TABLE
--
ALTER TABLE "feed_post" ADD COLUMN "repliesAt" timestamp without time zone;
--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "feed_comment"
    ADD CONSTRAINT "feed_comment_fk_0"
    FOREIGN KEY("postId")
    REFERENCES "feed_post"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR halkyone_halkyon
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_halkyon', '20261230123033990-replies-to-posts', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261230123033990-replies-to-posts', "timestamp" = now();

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
