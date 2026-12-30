BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "fediverse_post" (
    "id" bigserial PRIMARY KEY,
    "postId" uuid NOT NULL,
    "uri" text NOT NULL,
    "remote" text,
    "host" text,
    "name" text,
    "displayName" text,
    "url" text,
    "at" timestamp without time zone NOT NULL,
    "boosts" json NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "fediverse_post_post_idx" ON "fediverse_post" USING btree ("postId");
CREATE UNIQUE INDEX "fediverse_post_uri_idx" ON "fediverse_post" USING btree ("uri");
CREATE INDEX "fediverse_post_remote_idx" ON "fediverse_post" USING btree ("remote", "at");
CREATE INDEX "fediverse_post_host_idx" ON "fediverse_post" USING btree ("host", "at");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "fediverse_post"
    ADD CONSTRAINT "fediverse_post_fk_0"
    FOREIGN KEY("postId")
    REFERENCES "discussion_post"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR halkyone_halkyon
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_halkyon', '20261229235356760-fediverse-posts', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261229235356760-fediverse-posts', "timestamp" = now();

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
