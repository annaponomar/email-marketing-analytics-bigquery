WITH main AS (
 SELECT s.date AS datenew,
   sp.country AS country,
   acc.send_interval,
   acc.is_verified AS is_verified,
   acc.is_unsubscribed AS is_unsubscribed,
   COUNT(DISTINCT acc.id) AS account_cnt,
   0 AS sent_msg,
   0 AS open_msg,
   0 AS visit_msg
 FROM `data-analytics-mate.DA.account` acc
 JOIN `data-analytics-mate.DA.account_session` acs ON acc.id = acs.account_id
 JOIN `data-analytics-mate.DA.session` s ON acs.ga_session_id = s.ga_session_id
 JOIN `data-analytics-mate.DA.session_params` sp ON sp.ga_session_id = s.ga_session_id
 GROUP BY 1, 2, 3, 4, 5
 UNION ALL
 SELECT DATE_ADD(s.date, INTERVAL es.sent_date DAY) AS datenew,
   sp.country AS country,
   acc.send_interval,
   acc.is_verified AS is_verified,
   acc.is_unsubscribed AS is_unsubscribed,
   0 AS account_cnt,
   COUNT(DISTINCT es.id_message) AS sent_msg,
   COUNT(DISTINCT eo.id_message) AS open_msg,
   COUNT(DISTINCT ev.id_message) AS visit_msg
 FROM `data-analytics-mate.DA.email_sent` es
 JOIN `data-analytics-mate.DA.account` acc ON es.id_account = acc.id
 LEFT JOIN `data-analytics-mate.DA.email_open` eo ON es.id_message = eo.id_message
 LEFT JOIN `data-analytics-mate.DA.email_visit` ev ON eo.id_message = ev.id_message
 LEFT JOIN `data-analytics-mate.DA.account_session` acs ON acc.id = acs.account_id
 JOIN `data-analytics-mate.DA.session` s ON acs.ga_session_id = s.ga_session_id
 LEFT JOIN `data-analytics-mate.DA.session_params` sp ON s.ga_session_id = sp.ga_session_id
 GROUP BY 1, 2, 3, 4, 5
),


aggregated_metrics AS (
 SELECT
   datenew,
   country,
   send_interval,
   is_verified,
   is_unsubscribed,
   SUM(account_cnt) AS account_cnt,
   SUM(sent_msg) AS sent_msg,
   SUM(open_msg) AS open_msg,
   SUM(visit_msg) AS visit_msg
 FROM main
 GROUP BY
   datenew,
   country,
   send_interval,
   is_verified,
   is_unsubscribed
),
second AS (
 SELECT *,
   SUM(account_cnt) OVER(PARTITION BY country) AS total_country_account_cnt,
   SUM(sent_msg) OVER(PARTITION BY country) AS total_country_sent_cnt
 FROM aggregated_metrics
),
third AS (
 SELECT country,
   MAX(total_country_account_cnt) AS total_country_account_cnt,
   MAX(total_country_sent_cnt) AS total_country_sent_cnt
 FROM second
 GROUP BY country
),
ranked AS (
 SELECT *,
   DENSE_RANK() OVER(ORDER BY total_country_account_cnt DESC) AS rank_total_country_account_cnt,
   DENSE_RANK() OVER(ORDER BY total_country_sent_cnt DESC) AS rank_total_country_sent_cnt
 FROM third
)
SELECT s.datenew, s.country, s.send_interval, s.is_verified, s.is_unsubscribed,
      s.account_cnt, s.sent_msg, s.open_msg, s.visit_msg,
      r.total_country_account_cnt, r.total_country_sent_cnt,
      r.rank_total_country_account_cnt, r.rank_total_country_sent_cnt
FROM ranked r
JOIN second s ON s.country = r.country
WHERE r.rank_total_country_sent_cnt <= 10 OR r.rank_total_country_account_cnt <= 10
