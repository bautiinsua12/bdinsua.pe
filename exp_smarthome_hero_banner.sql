

---------------------------------------
-- EXPERIMENTO SMARTHOME HERO BANNER --
---------------------------------------


DECLARE v_fecha_inicio STRING DEFAULT '20260302'; 
DECLARE v_fecha_fin STRING DEFAULT '20260302';

WITH experimento AS (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') AS variant,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'experiment'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE 'https://www.personal.com.ar/smarthome%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') LIKE '%testa/b'
GROUP BY ALL
),

clicks AS (
SELECT
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  CASE 
    WHEN items.promotion_name LIKE 'senti la seguridad%' THEN '1 :: testa/b'
    WHEN items.promotion_name LIKE 'tu hogar, mas inteligente%' THEN '2 :: testa/b'
    ELSE 'Otra' 
  END AS click_variant,
  COUNT(*) as clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND event_name = 'select_promotion'
  AND (items.promotion_name LIKE 'senti la seguridad%' OR items.promotion_name LIKE 'tu hogar, mas inteligente%')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'creative_name') = 'herobanner'
GROUP BY ALL
)

SELECT
  e.fecha,
  e.variant,
  COUNT(DISTINCT e.user_pseudo_id) AS usuarios,
  COUNT(DISTINCT e.session_id) AS sesiones,
  COUNT(DISTINCT IF(c.clicks > 0, e.session_id, NULL)) AS sesiones_con_click,
  SUM(IFNULL(c.clicks, 0)) AS total_clicks,
  ROUND(SAFE_DIVIDE(SUM(IFNULL(c.clicks, 0)), COUNT(DISTINCT e.session_id)) * 100, 2) AS ctr_clicks,
FROM experimento e
LEFT JOIN clicks c 
  ON e.session_id = c.session_id 
  AND e.variant = c.click_variant 
GROUP BY 1, 2
ORDER BY e.variant;