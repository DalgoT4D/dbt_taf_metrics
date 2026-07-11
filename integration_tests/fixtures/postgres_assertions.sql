-- Hand-computed expectations for the Postgres fixture data. Raises (fails the
-- CI job) on any mismatch. Run after `dbt build`.

do $$
declare
  n int;
  s text;
begin
  -- melt: 15 answers (kobo 4, daily_issue_form 2, scto 6, commcare 3),
  -- metadata keys excluded, Formplayer submission filtered
  select count(*) into n from analytics_taf_metrics.survey_answers;
  if n != 15 then raise exception 'survey_answers: expected 15 rows, got %', n; end if;

  -- dedupe: later Airbyte extract wins for kobo _id=1
  select answer into s from analytics_taf_metrics.survey_answers
   where submission_id = 'kobo-uuid-1' and question = 'group_a/hh_size';
  if s != '6' then raise exception 'dedupe: expected hh_size=6 (later extract), got %', s; end if;

  -- CommCare Formplayer submission excluded entirely
  select count(*) into n from analytics_taf_metrics.survey_submissions
   where submission_id = 'cc-sub-2';
  if n != 0 then raise exception 'Formplayer submission cc-sub-2 not filtered'; end if;

  -- submissions grain
  select count(*) into n from analytics_taf_metrics.survey_submissions;
  if n != 6 then raise exception 'survey_submissions: expected 6, got %', n; end if;

  -- respondent linkage (SCTO caseid, CommCare case_id)
  select respondent_id into s from analytics_taf_metrics.survey_submissions where submission_id = 'uuid:s1';
  if s != 'hh-77' then raise exception 'scto caseid: expected hh-77, got %', s; end if;
  select respondent_id into s from analytics_taf_metrics.survey_submissions where submission_id = 'cc-sub-1';
  if s != 'case-9' then raise exception 'commcare case_id: expected case-9, got %', s; end if;

  -- SurveyCTO timestamp parsing ("Jul 3, 2026 4:05:10 PM")
  select count(*) into n from analytics_taf_metrics.survey_submissions
   where submission_id = 'uuid:s2' and cast(submitted_at as date) = '2026-07-03';
  if n != 1 then raise exception 'scto SubmissionDate parse failed for uuid:s2'; end if;

  -- daily active workers: Jul 1 = 3 (worker_a, enum_1, cc-user-1); Jul 2 = 2; Jul 3 = 1
  select daw into n from analytics_taf_metrics.metrics_survey_activity where date = '2026-07-01';
  if n != 3 then raise exception 'DAW 2026-07-01: expected 3, got %', n; end if;
  select daw into n from analytics_taf_metrics.metrics_survey_activity where date = '2026-07-02';
  if n != 2 then raise exception 'DAW 2026-07-02: expected 2, got %', n; end if;

  -- rolling 7-day WAW accumulates 3 -> 4 -> 5 over the three active days
  select waw_rolling into n from analytics_taf_metrics.metrics_survey_activity where date = '2026-07-03';
  if n != 5 then raise exception 'WAW rolling 2026-07-03: expected 5, got %', n; end if;

  -- location completeness: only kobo enrollment on Jul 1 has GPS
  select count(*) into n from analytics_taf_metrics.metrics_survey_quality
   where location_completeness = 1.0 and survey_id = 'enrollment' and date = '2026-07-01';
  if n != 1 then raise exception 'location completeness for kobo enrollment 2026-07-01 wrong'; end if;

  raise notice 'all integration assertions passed';
end $$;
