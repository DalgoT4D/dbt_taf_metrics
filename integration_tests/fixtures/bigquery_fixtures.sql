-- BigQuery fixture data for the chat-source integration test.
-- Shapes match the Glific BigQuery export (bigquery_schema.ex) and the
-- Turn.io data dictionary. Run as one multi-statement script:
--   bq query --use_legacy_sql=false < bigquery_fixtures.sql
--
-- Cross-source identity: the same human appears as Glific phone
-- 256700000001 and Turn urn whatsapp:+256700000001 — the assertions verify
-- the join-preserving hash gives them one user_id.

create schema if not exists taf_ci_glific;
create schema if not exists taf_ci_turn;

create or replace table taf_ci_glific.messages (
  id int64, contact_phone string, flow string, user_name string, body string,
  type string, media_url string, bsp_status string, is_hsm bool,
  flow_id int64, flow_name string, flow_uuid string, flow_label string,
  sent_at timestamp, inserted_at timestamp, updated_at timestamp
);
insert into taf_ci_glific.messages values
  -- duplicate export rows for id 101: dedupe must keep the later updated_at
  (101, '256700000001', 'inbound', null, 'hi (stale)', 'text', null, 'delivered', false,
   null, null, null, null, timestamp '2026-07-01 09:00:00', timestamp '2026-07-01 09:00:00', timestamp '2026-07-01 09:00:00'),
  (101, '256700000001', 'inbound', null, 'hi', 'text', null, 'read', false,
   null, null, null, null, timestamp '2026-07-01 09:00:00', timestamp '2026-07-01 09:00:00', timestamp '2026-07-01 09:30:00'),
  (102, '256700000001', 'outbound', null, 'welcome!', 'text', null, 'delivered', false,
   7, 'welcome_flow', 'fl-uuid-7', null, timestamp '2026-07-01 09:01:00', timestamp '2026-07-01 09:01:00', timestamp '2026-07-01 09:01:00'),
  (103, '256700000001', 'outbound', 'Staff Jane', 'hello from support', 'text', null, 'delivered', false,
   null, null, null, null, timestamp '2026-07-01 09:05:00', timestamp '2026-07-01 09:05:00', timestamp '2026-07-01 09:05:00'),
  (104, '256700000002', 'inbound', null, 'mambo', 'text', null, 'delivered', false,
   null, null, null, null, timestamp '2026-07-02 10:00:00', timestamp '2026-07-02 10:00:00', timestamp '2026-07-02 10:00:00');

create or replace table taf_ci_glific.contacts (
  id int64, phone string, name string, language string, status string,
  optin_time timestamp, optout_time timestamp, last_message_at timestamp,
  fields array<struct<label string, value string, type string, inserted_at timestamp>>,
  group_labels string, contact_type string,
  inserted_at timestamp, updated_at timestamp
);
insert into taf_ci_glific.contacts values
  (1, '256700000001', 'Contact A', 'en', 'valid',
   timestamp '2026-06-01 08:00:00', null, timestamp '2026-07-01 09:00:00',
   [struct('District', 'Kampala', 'string', timestamp '2026-06-01 08:00:00')],
   'farmers', null, timestamp '2026-06-01 08:00:00', timestamp '2026-07-01 09:00:00'),
  (2, '256700000002', 'Contact B', 'sw', 'valid',
   timestamp '2026-06-15 08:00:00', null, timestamp '2026-07-02 10:00:00',
   [], null, null, timestamp '2026-06-15 08:00:00', timestamp '2026-07-02 10:00:00');

create or replace table taf_ci_turn.messages (
  id int64, direction string, from_addr string, author_type string, author string,
  chat_id int64, content string, message_type string, has_media bool,
  last_status string, in_reply_to string, inserted_at timestamp
);
insert into taf_ci_turn.messages values
  -- Turn streams updates as new rows: two rows for id 201, keep latest
  (201, 'inbound', '+256700000001', null, null, 900, 'question about seeds', 'text', false,
   'delivered', null, timestamp '2026-07-01 12:00:00'),
  (201, 'inbound', '+256700000001', null, null, 900, 'question about seeds', 'text', false,
   'read', null, timestamp '2026-07-01 12:01:00'),
  (202, 'outbound', null, 'SYSTEM', '{"journey_uuid":"j-1"}', 900, 'auto reply', 'text', false,
   'delivered', null, timestamp '2026-07-01 12:02:00'),
  (203, 'outbound', null, 'OWNER', '{"name":"Operator Sam"}', 900, 'manual reply', 'text', false,
   'delivered', null, timestamp '2026-07-01 12:10:00');

create or replace table taf_ci_turn.chats (
  id int64, owner string, contact_id int64, state string,
  inbound_timestamp timestamp, outbound_timestamp timestamp, updated_at timestamp
);
insert into taf_ci_turn.chats values
  (900, '+256700000001', 500, 'OPEN',
   timestamp '2026-07-01 12:00:00', timestamp '2026-07-01 12:10:00', timestamp '2026-07-01 12:10:00');

create or replace table taf_ci_turn.contacts (
  id int64, urn string, details string, is_deleted bool,
  inserted_at timestamp, updated_at timestamp
);
insert into taf_ci_turn.contacts values
  (500, 'whatsapp:+256700000001', '{"district":"Kampala","language":"en"}', false,
   timestamp '2026-06-01 08:00:00', timestamp '2026-07-01 12:00:00');
