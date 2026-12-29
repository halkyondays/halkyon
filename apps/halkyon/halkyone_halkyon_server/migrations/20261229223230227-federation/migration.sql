BEGIN;

--
-- Function: gen_random_uuid_v7()
-- Source: https://gist.github.com/kjmph/5bd772b2c2df145aa645b837da7eca74
-- License: MIT (copyright notice included on the generator source code).
--
create or replace function gen_random_uuid_v7()
returns uuid
as $$
begin
  -- use random v4 uuid as starting point (which has the same variant we need)
  -- then overlay timestamp
  -- then set version 7 by flipping the 2 and 1 bit in the version 4 string
  return encode(
    set_bit(
      set_bit(
        overlay(uuid_send(gen_random_uuid())
                placing substring(int8send(floor(extract(epoch from clock_timestamp()) * 1000)::bigint) from 3)
                from 1 for 6
        ),
        52, 1
      ),
      53, 1
    ),
    'hex')::uuid;
end
$$
language plpgsql
volatile;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "federated_person" (
    "id" bigserial PRIMARY KEY,
    "authUserId" uuid NOT NULL,
    "actorId" uuid NOT NULL,
    "since" timestamp without time zone NOT NULL,
    "pausedAt" timestamp without time zone
);

-- Indexes
CREATE UNIQUE INDEX "federated_person_person_idx" ON "federated_person" USING btree ("authUserId");
CREATE UNIQUE INDEX "federated_person_actor_idx" ON "federated_person" USING btree ("actorId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "activitypub_activity" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "name" text NOT NULL,
    "sender" text NOT NULL,
    "document" text NOT NULL,
    "isPublic" boolean NOT NULL,
    "object" text,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "activitypub_activity_name_idx" ON "activitypub_activity" USING btree ("name");
CREATE INDEX "activitypub_activity_outbox_idx" ON "activitypub_activity" USING btree ("sender", "isPublic", "name");
CREATE INDEX "activitypub_activity_object_idx" ON "activitypub_activity" USING btree ("object");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "activitypub_delivery" (
    "id" bigserial PRIMARY KEY,
    "activityId" uuid NOT NULL,
    "target" text NOT NULL,
    "isActor" boolean NOT NULL,
    "host" text NOT NULL,
    "orderingKey" text,
    "attempts" bigint NOT NULL,
    "dueAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE INDEX "activitypub_delivery_due_idx" ON "activitypub_delivery" USING btree ("dueAt");
CREATE INDEX "activitypub_delivery_order_idx" ON "activitypub_delivery" USING btree ("orderingKey", "id");
CREATE INDEX "activitypub_delivery_activity_idx" ON "activitypub_delivery" USING btree ("activityId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "activitypub_follower" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "identifier" text NOT NULL,
    "remoteActorId" uuid NOT NULL,
    "activity" text NOT NULL,
    "isAccepted" boolean NOT NULL,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "activitypub_follower_unique_idx" ON "activitypub_follower" USING btree ("identifier", "remoteActorId");
CREATE INDEX "activitypub_follower_remote_actor_idx" ON "activitypub_follower" USING btree ("remoteActorId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "activitypub_following" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "identifier" text NOT NULL,
    "remoteActorId" uuid NOT NULL,
    "activity" text NOT NULL,
    "isAccepted" boolean NOT NULL,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "activitypub_following_unique_idx" ON "activitypub_following" USING btree ("identifier", "remoteActorId");
CREATE INDEX "activitypub_following_remote_actor_idx" ON "activitypub_following" USING btree ("remoteActorId");
CREATE INDEX "activitypub_following_activity_idx" ON "activitypub_following" USING btree ("activity");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "activitypub_received" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "activity" text NOT NULL,
    "inbox" text NOT NULL,
    "receivedAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "activitypub_received_unique_idx" ON "activitypub_received" USING btree ("activity", "inbox");
CREATE INDEX "activitypub_received_at_idx" ON "activitypub_received" USING btree ("receivedAt");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "activitypub_remote_actor" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "uri" text NOT NULL,
    "host" text NOT NULL,
    "document" text NOT NULL,
    "inbox" text NOT NULL,
    "sharedInbox" text,
    "fetchedAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "activitypub_remote_actor_uri_idx" ON "activitypub_remote_actor" USING btree ("uri");
CREATE INDEX "activitypub_remote_actor_fetched_idx" ON "activitypub_remote_actor" USING btree ("fetchedAt");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "federation_blocked_domain" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "domain" text NOT NULL,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "federation_blocked_domain_domain_idx" ON "federation_blocked_domain" USING btree ("domain");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "federation_identity" (
    "id" uuid PRIMARY KEY DEFAULT gen_random_uuid_v7(),
    "identifier" text NOT NULL,
    "rsaKey" bytea,
    "ed25519Key" bytea,
    "createdAt" timestamp without time zone NOT NULL,
    "deletedAt" timestamp without time zone
);

-- Indexes
CREATE UNIQUE INDEX "federation_identity_identifier_idx" ON "federation_identity" USING btree ("identifier");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "activitypub_delivery"
    ADD CONSTRAINT "activitypub_delivery_fk_0"
    FOREIGN KEY("activityId")
    REFERENCES "activitypub_activity"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "activitypub_follower"
    ADD CONSTRAINT "activitypub_follower_fk_0"
    FOREIGN KEY("remoteActorId")
    REFERENCES "activitypub_remote_actor"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "activitypub_following"
    ADD CONSTRAINT "activitypub_following_fk_0"
    FOREIGN KEY("remoteActorId")
    REFERENCES "activitypub_remote_actor"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR halkyone_halkyon
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('halkyone_halkyon', '20261229223230227-federation', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261229223230227-federation', "timestamp" = now();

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
