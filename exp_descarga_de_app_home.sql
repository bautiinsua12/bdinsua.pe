
-- VIEW PROMOTION --

DECLARE v_fecha_inicio STRING DEFAULT '20260303'; 
DECLARE v_fecha_fin STRING DEFAULT '20260303';

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  items.item_name, 
  COUNT(DISTINCT user_pseudo_id) AS usuarios,
  COUNT(DISTINCT CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sesiones,
  count(*) as event_count
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'view_promotion'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'jumbotron'
  AND items.item_name NOT LIKE 'aprovecha tus gigas al maximo'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY ALL


-- SELECT PROMOTION --

DECLARE v_fecha_inicio STRING DEFAULT '20260303'; 
DECLARE v_fecha_fin STRING DEFAULT '20260303';

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  items.item_name,
  items.promotion_name,
  COUNT(DISTINCT user_pseudo_id) AS usuarios,
  COUNT(DISTINCT CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sesiones,
  count(*) as event_count
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'select_promotion'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'jumbotron'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY ALL


-- EXPERIMENT --

DECLARE v_fecha_inicio STRING DEFAULT '20260303'; 
DECLARE v_fecha_fin STRING DEFAULT '20260303';

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') AS variant,
  COUNT(DISTINCT user_pseudo_id) AS usuarios,
  COUNT(DISTINCT CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sesiones,
  COUNT(*) AS event_count
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'experiment'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND REGEXP_CONTAINS((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant'),r'jumbotron|incentivo')
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY ALL





DECLARE v_fecha_inicio STRING DEFAULT '20251101'; 
DECLARE v_fecha_fin STRING DEFAULT '20260305';

CREATE OR REPLACE TABLE telecom-bq.TEMP_Xime_e4.Personal_Home_Exp_Descarga_de_App AS (

WITH 

vp as (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  CASE 
    WHEN items.item_name LIKE 'gestiona todos tus servicios desde la app mi personal' THEN '1.O :: default'
    WHEN items.item_name LIKE 'descubri todo lo que podes hacer desde mi personal' THEN '1.1 :: incentivo-uso-mi-personal-flow'
    WHEN items.item_name LIKE '¡sumate a personal pay!' THEN '1.2 :: jumbotron-descarga-ppay'
    WHEN items.item_name LIKE '¡aprovecha los reintegros!' THEN '1.3 :: jumbotron-incentivo-ppay'
    WHEN items.item_name LIKE '¡descarga la app de flow!' THEN '1.4 :: jumbotron-descarga-flow'
    WHEN items.item_name LIKE 'tus contenidos favoritos en flow' THEN '1.5 :: jumbotron-incentivo-flow'
  ELSE 'Otra' 
  END AS variante,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  count(*) as views
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'view_promotion'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'jumbotron'
  AND items.item_name NOT LIKE 'aprovecha tus gigas al maximo'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY ALL
),

sp as (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  CASE 
    WHEN items.item_name LIKE 'gestiona todos tus servicios desde la app mi personal' THEN '1.O :: default'
    WHEN items.item_name LIKE 'descubri todo lo que podes hacer desde mi personal' THEN '1.1 :: incentivo-uso-mi-personal-flow'
    WHEN items.item_name LIKE '¡sumate a personal pay!' THEN '1.2 :: jumbotron-descarga-ppay'
    WHEN items.item_name LIKE '¡aprovecha los reintegros!' THEN '1.3 :: jumbotron-incentivo-ppay'
    WHEN items.item_name LIKE '¡descarga la app de flow!' THEN '1.4 :: jumbotron-descarga-flow'
    WHEN items.item_name LIKE 'tus contenidos favoritos en flow' THEN '1.5 :: jumbotron-incentivo-flow'
  ELSE 'Otra' 
  END AS variante,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  count(*) as clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'select_promotion'
  AND items.item_name NOT LIKE 'aprovecha tus gigas al maximo'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'jumbotron'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY ALL
)

SELECT
  v.fecha,
  v.variante,
  COUNT(DISTINCT v.user_pseudo_id) as usuarios,
  COUNT(DISTINCT v.session_id) as sesiones,
  COUNT(DISTINCT IF(s.clicks > 0, v.session_id, NULL)) AS sesiones_con_click
  FROM vp v
LEFT JOIN sp s
  ON v.session_id = s.session_id
  AND v.fecha = s.fecha
GROUP BY ALL
)









