


---------------------------------------
-- EXPERIMENTO HOME AUTOGESTION --
---------------------------------------



DECLARE v_fecha_inicio STRING DEFAULT '20260225'; 
DECLARE v_fecha_fin STRING DEFAULT '20260303'; 

CREATE OR REPLACE TABLE telecom-bq.TEMP_Xime_e4.Personal_Home_Exp_Autogestion AS (

WITH 
home AS (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') as screen_name
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'page_view'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY fecha, screen_name, user_pseudo_id, session_id
),

experimento AS (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') AS variant,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',
  CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'experiment'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') LIKE ANY ('3.1%', '3.2%', '3.3%', '3.4%')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'feature') LIKE 'personalization%'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY fecha, variant, user_pseudo_id, session_id
),

clicks AS (
SELECT
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  COUNT(*) AS clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'ui_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') LIKE 'gestiona tus servicios'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY user_pseudo_id, session_id
)

SELECT
  h.fecha,
  e.variant,
  COUNT(DISTINCT h.user_pseudo_id) AS usuarios,
  COUNT(DISTINCT h.session_id) AS sesiones,
  COUNT(DISTINCT IF(c.clicks > 0, h.session_id, NULL)) AS sesiones_con_click,
  SUM(IFNULL(c.clicks,0)) AS total_clicks,
  SUM(IFNULL(c.clicks,0)) / COUNT(DISTINCT h.session_id) AS ctr,
  ROUND(SAFE_DIVIDE(SUM(IFNULL(c.clicks,0)),COUNT(DISTINCT h.session_id)) * 100,2) AS ctr_clicks,
  ROUND(SAFE_DIVIDE(COUNT(DISTINCT IF(c.clicks > 0, h.session_id, NULL)),COUNT(DISTINCT h.session_id)) * 100,2 ) AS ctr_sesiones
FROM home h
LEFT JOIN experimento e
 ON h.session_id = e.session_id
LEFT JOIN clicks c
  ON h.session_id = c.session_id
GROUP BY ALL
ORDER BY  e.variant
)