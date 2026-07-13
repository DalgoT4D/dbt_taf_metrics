-- Connector-shaped fixture data for the Postgres integration test.
-- Shapes verified against real Dalgo connector output:
--   Kobo/SCTO/CommCare: {id, cursor, data JSON} envelope (dbt_shri, dbt_stir)
-- Idempotent: drops and recreates the staging schema.

drop schema if exists staging cascade;
create schema staging;

-- KoboToolbox: one table per form; note the duplicate _id=1 rows with
-- different _airbyte_extracted_at (dedupe must keep the later one).
create table staging.enrollment (
  _id numeric, data jsonb, "end" varchar, endtime varchar, _submission_time varchar,
  _airbyte_raw_id varchar, _airbyte_extracted_at timestamptz, _airbyte_meta jsonb
);
insert into staging.enrollment values
 (1, '{"_id":1,"_uuid":"kobo-uuid-1","_submission_time":"2026-07-01T10:00:00","_submitted_by":"worker_a","__version__":"vXYZ1","_geolocation":[0.31,32.58],"formhub/uuid":"fh1","meta/instanceID":"uuid:k1","start":"2026-07-01T09:50:00","end":"2026-07-01T10:00:00","group_a/consent":"yes","group_a/hh_size":"5","comments":"all good"}',
  '2026-07-01T10:00:00','2026-07-01T10:00:00','2026-07-01T10:00:00','r1','2026-07-01 11:00:00+00','{}'),
 (1, '{"_id":1,"_uuid":"kobo-uuid-1","_submission_time":"2026-07-01T10:00:00","_submitted_by":"worker_a","__version__":"vXYZ1","_geolocation":[0.31,32.58],"formhub/uuid":"fh1","meta/instanceID":"uuid:k1","start":"2026-07-01T09:50:00","end":"2026-07-01T10:00:00","group_a/consent":"yes","group_a/hh_size":"6","comments":"edited"}',
  '2026-07-01T10:00:00','2026-07-01T10:00:00','2026-07-01T10:00:00','r1b','2026-07-02 11:00:00+00','{}'),
 (2, '{"_id":2,"_uuid":"kobo-uuid-2","_submission_time":"2026-07-02T14:30:00","_submitted_by":"worker_b","__version__":"vXYZ1","_geolocation":[null,null],"formhub/uuid":"fh1","meta/instanceID":"uuid:k2","group_a/consent":"no"}',
  null,null,'2026-07-02T14:30:00','r2','2026-07-02 15:00:00+00','{}');

create table staging.daily_issue_form (
  _id numeric, data jsonb, "end" varchar, endtime varchar, _submission_time varchar,
  _airbyte_raw_id varchar, _airbyte_extracted_at timestamptz, _airbyte_meta jsonb
);
insert into staging.daily_issue_form values
 (10, '{"_id":10,"_uuid":"kobo-uuid-10","_submission_time":"2026-07-02T08:00:00","_submitted_by":"worker_a","__version__":"vDIF1","issue_type":"outage water","severity":"3"}',
  null,null,'2026-07-02T08:00:00','r10','2026-07-02 09:00:00+00','{}');

-- KoboToolbox asset_contents stream (source-kobotoolbox >= 0.4.0): form
-- definitions, one row per content.survey / content.choices row.
-- The Enrollment asset's display name would NOT normalize to its table name
-- (tests the form_map override); Daily Issue Form exercises the heuristic.
create table staging.asset_contents (
  asset_uid varchar, asset_name varchar, version_id varchar, sheet varchar,
  row_index numeric, "row" jsonb, translations jsonb,
  _airbyte_raw_id varchar, _airbyte_extracted_at timestamptz, _airbyte_meta jsonb
);
insert into staging.asset_contents values
 ('aEnroll123','Enrollment Survey 2026!','vXYZ1','survey',0,
  '{"type":"begin_group","name":"group_a","$xpath":"group_a"}','["English (en)"]','d0','2026-07-02 11:00:00+00','{}'),
 ('aEnroll123','Enrollment Survey 2026!','vXYZ1','survey',1,
  '{"type":"select_one","name":"consent","$xpath":"group_a/consent","label":["Do you consent?"],"select_from_list_name":"yesno","required":"true"}','["English (en)"]','d1','2026-07-02 11:00:00+00','{}'),
 ('aEnroll123','Enrollment Survey 2026!','vXYZ1','survey',2,
  '{"type":"integer","name":"hh_size","$xpath":"group_a/hh_size","label":["Household size"]}','["English (en)"]','d2','2026-07-02 11:00:00+00','{}'),
 ('aEnroll123','Enrollment Survey 2026!','vXYZ1','survey',3,
  '{"type":"end_group"}','["English (en)"]','d3','2026-07-02 11:00:00+00','{}'),
 ('aEnroll123','Enrollment Survey 2026!','vXYZ1','survey',4,
  '{"type":"text","name":"comments","$xpath":"comments","label":["Comments"]}','["English (en)"]','d4','2026-07-02 11:00:00+00','{}'),
 ('aEnroll123','Enrollment Survey 2026!','vXYZ1','choices',0,
  '{"list_name":"yesno","name":"yes","label":["Yes"]}','["English (en)"]','d5','2026-07-02 11:00:00+00','{}'),
 ('aEnroll123','Enrollment Survey 2026!','vXYZ1','choices',1,
  '{"list_name":"yesno","name":"no","label":["No"]}','["English (en)"]','d6','2026-07-02 11:00:00+00','{}'),
 ('aDIF456','Daily Issue Form','vDIF1','survey',0,
  '{"type":"select_multiple","name":"issue_type","$xpath":"issue_type","label":["Issue type"],"select_from_list_name":"issues"}','["English (en)"]','d7','2026-07-02 11:00:00+00','{}'),
 ('aDIF456','Daily Issue Form','vDIF1','survey',1,
  '{"type":"integer","name":"severity","$xpath":"severity","label":["Severity (1-5)"]}','["English (en)"]','d8','2026-07-02 11:00:00+00','{}'),
 ('aDIF456','Daily Issue Form','vDIF1','choices',0,
  '{"list_name":"issues","name":"outage","label":["Power outage"]}','["English (en)"]','d9','2026-07-02 11:00:00+00','{}'),
 ('aDIF456','Daily Issue Form','vDIF1','choices',1,
  '{"list_name":"issues","name":"water","label":["Water supply"]}','["English (en)"]','d10','2026-07-02 11:00:00+00','{}');

-- SurveyCTO: KEY / data / SubmissionDate ("Mon D, YYYY H:MM:SS AM") / endtime
create table staging.household_survey (
  "KEY" varchar, data jsonb, "SubmissionDate" varchar, endtime varchar,
  _airbyte_raw_id varchar, _airbyte_extracted_at timestamptz, _airbyte_meta jsonb
);
insert into staging.household_survey values
 ('uuid:s1', '{"KEY":"uuid:s1","SubmissionDate":"Jul 1, 2026 10:15:00 AM","starttime":"Jul 1, 2026 9:45:00 AM","endtime":"Jul 1, 2026 10:15:00 AM","duration":"1800","formdef_version":"2601","userid":"enum_1","username":"enum1","deviceid":"dev1","instanceID":"uuid:s1","caseid":"hh-77","consent":"1","resp_age":"34","water_source":"borehole"}',
  'Jul 1, 2026 10:15:00 AM','Jul 1, 2026 10:15:00 AM','s1','2026-07-01 11:00:00+00','{}'),
 ('uuid:s2', '{"KEY":"uuid:s2","SubmissionDate":"Jul 3, 2026 4:05:10 PM","formdef_version":"2602","userid":"enum_2","instanceID":"uuid:s2","consent":"1","resp_age":"51","water_source":"piped"}',
  'Jul 3, 2026 4:05:10 PM',null,'s2','2026-07-03 17:00:00+00','{}');

-- CommCare: id / indexed_on / data. Second row is a Formplayer (web preview)
-- submission that the staging filter must exclude.
create table staging.registration_form (
  id varchar, indexed_on varchar, data jsonb,
  _airbyte_raw_id varchar, _airbyte_extracted_at timestamptz, _airbyte_meta jsonb
);
insert into staging.registration_form values
 ('cc-sub-1','2026-07-01T10:31:00',
  '{"id":"cc-sub-1","app_id":"app1","build_id":"build-9","domain":"proj","received_on":"2026-07-01T10:30:00.000000Z","metadata":{"deviceID":"359872"},"form":{"@name":"Registration","@version":"12","@xmlns":"http://openrosa.org/formdesigner/ABC","#type":"data","meta":{"userID":"cc-user-1","username":"flw1","appVersion":"CommCare 2.53"},"case":{"@case_id":"case-9"},"beneficiary_name":"REDACTED","age":"30","village":"Kyanja"}}',
  'c1','2026-07-01 11:00:00+00','{}'),
 ('cc-sub-2','2026-07-02T09:00:00',
  '{"id":"cc-sub-2","app_id":"app1","build_id":"build-9","domain":"proj","received_on":"2026-07-02T08:55:00.000000Z","metadata":{"deviceID":"Formplayer"},"form":{"@name":"Registration","@version":"12","@xmlns":"http://openrosa.org/formdesigner/ABC","#type":"data","meta":{"userID":"cc-user-9","username":"webuser","appVersion":"Formplayer"},"age":"99"}}',
  'c2','2026-07-02 09:30:00+00','{}');
