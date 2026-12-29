BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "published_part" (
    "id" bigserial PRIMARY KEY,
    "publishedStudysetId" bigint NOT NULL,
    "authUserId" uuid NOT NULL,
    "studysetId" uuid NOT NULL,
    "actorId" uuid NOT NULL,
    "name" text NOT NULL,
    "parentStudysetId" uuid,
    "position" text NOT NULL DEFAULT ''::text,
    "title" text NOT NULL DEFAULT ''::text,
    "secondaryTitle" text,
    "description" text,
    "license" text,
    "studysetCount" bigint NOT NULL DEFAULT 0,
    "cardCount" bigint NOT NULL DEFAULT 0,
    "noteCount" bigint NOT NULL DEFAULT 0,
    "pathCount" bigint NOT NULL DEFAULT 0,
    "pdfCount" bigint NOT NULL DEFAULT 0,
    "digest" text NOT NULL,
    "firstVersion" bigint NOT NULL,
    "changedVersion" bigint NOT NULL,
    "goneVersion" bigint
);

-- Indexes
CREATE UNIQUE INDEX "published_part_name_idx" ON "published_part" USING btree ("name");
CREATE UNIQUE INDEX "published_part_actor_idx" ON "published_part" USING btree ("actorId");
CREATE UNIQUE INDEX "published_part_studyset_idx" ON "published_part" USING btree ("authUserId", "studysetId");
CREATE INDEX "published_part_published_idx" ON "published_part" USING btree ("publishedStudysetId");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "published_part"
    ADD CONSTRAINT "published_part_fk_0"
    FOREIGN KEY("publishedStudysetId")
    REFERENCES "published_studyset"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR halkyone_halkyon
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_halkyon', '20261229222107740-published-parts', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261229222107740-published-parts', "timestamp" = now();

--
-- MIGRATION VERSION FOR halkyone_base
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_base', '20261221005533522-passkeys', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261221005533522-passkeys', "timestamp" = now();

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
