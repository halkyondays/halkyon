BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "elsewhere_release" (
    "id" bigserial PRIMARY KEY,
    "elsewhereStudysetId" bigint NOT NULL,
    "version" bigint NOT NULL,
    "hash" text NOT NULL,
    "about" text NOT NULL,
    "usedAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "elsewhere_release_version_idx" ON "elsewhere_release" USING btree ("elsewhereStudysetId", "version");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "elsewhere_studyset" (
    "id" bigserial PRIMARY KEY,
    "publicId" uuid NOT NULL,
    "address" text NOT NULL,
    "listing" text NOT NULL,
    "checkedAt" timestamp without time zone NOT NULL,
    "goneAt" timestamp without time zone
);

-- Indexes
CREATE UNIQUE INDEX "elsewhere_studyset_public_idx" ON "elsewhere_studyset" USING btree ("publicId");
CREATE UNIQUE INDEX "elsewhere_studyset_address_idx" ON "elsewhere_studyset" USING btree ("address");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "release_contents" (
    "id" bigserial PRIMARY KEY,
    "publishedStudysetId" bigint NOT NULL,
    "version" bigint NOT NULL,
    "document" text NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "release_contents_version_idx" ON "release_contents" USING btree ("publishedStudysetId", "version");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "elsewhere_release"
    ADD CONSTRAINT "elsewhere_release_fk_0"
    FOREIGN KEY("elsewhereStudysetId")
    REFERENCES "elsewhere_studyset"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "release_contents"
    ADD CONSTRAINT "release_contents_fk_0"
    FOREIGN KEY("publishedStudysetId")
    REFERENCES "published_studyset"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR halkyone_halkyon
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_halkyon', '20261230104841473-studysets-elsewhere', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261230104841473-studysets-elsewhere', "timestamp" = now();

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
