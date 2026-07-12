-- Hand-computed expectations for the BigQuery chat fixtures. BigQuery ASSERT
-- aborts the script (fails CI) on any mismatch. Run after `dbt build`.
--   bq query --use_legacy_sql=false < bigquery_assertions.sql

-- dedupe: glific id 101 twice + turn id 201 twice collapse -> 7 messages
assert (select count(*) from analytics_ci_taf_metrics.messages) = 7
  as 'messages: expected 7 rows after dedupe';

-- glific dedupe kept the later updated_at row
assert (select count(*) from analytics_ci_taf_metrics.messages
        where source_system = 'glific' and message_id = '101'
          and delivery_status = 'read') = 1
  as 'glific dedupe: expected latest row (bsp_status=read) for id 101';

-- sender_type mapping: 3 user, 2 assistant, 2 system
assert (select count(*) from analytics_ci_taf_metrics.messages where sender_type = 'user') = 3
  as 'expected 3 user messages';
assert (select count(*) from analytics_ci_taf_metrics.messages where sender_type = 'assistant') = 2
  as 'expected 2 assistant messages (glific flow + turn SYSTEM)';
assert (select count(*) from analytics_ci_taf_metrics.messages where sender_type = 'system') = 2
  as 'expected 2 system messages (glific staff + turn OWNER)';

-- join-preserving PII hash: glific 256700000001 and turn whatsapp:+256700000001
-- are the same person -> identical user_id across sources
assert (
  (select user_id from analytics_ci_taf_metrics.messages
    where source_system = 'glific' and message_id = '101')
  =
  (select user_id from analytics_ci_taf_metrics.messages
    where source_system = 'turn' and message_id = '201')
) as 'hash_pii: glific and turn ids for the same phone must match';

-- and no raw phone number appears as a user_id
assert (select count(*) from analytics_ci_taf_metrics.messages
        where user_id like '%256700000001%') = 0
  as 'PII: raw phone leaked into user_id';

-- distinct active users: contact 1 (glific+turn, Jul 1) + contact 2 (Jul 2)
assert (select count(distinct user_id) from analytics_ci_taf_metrics.messages
        where sender_type = 'user') = 2
  as 'expected 2 distinct active users';

-- rolling activity: DAU on Jul 2 = 1, MAU(30d) on Jul 2 = 2
assert (select dau from analytics_ci_taf_metrics.metrics_chat_activity
        where date = '2026-07-02' and property = '_all') = 1
  as 'DAU 2026-07-02 (_all): expected 1';
assert (select mau_rolling from analytics_ci_taf_metrics.metrics_chat_activity
        where date = '2026-07-02' and property = '_all') = 2
  as 'MAU rolling 2026-07-02 (_all): expected 2';

-- property cut: district=Kampala arrives from BOTH sources for one user_id
assert (select count(distinct user_id) from analytics_ci_taf_metrics.contact_properties
        where property = 'district' and value = 'Kampala') = 1
  as 'contact_properties: district should unify to 1 user across sources';

select 'all bigquery integration assertions passed' as status;
