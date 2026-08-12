DECLARE today_date STRING DEFAULT REPLACE(CAST(CURRENT_DATE() AS STRING), '-', '');
DECLARE last_week_date STRING DEFAULT REPLACE(CAST(DATE_SUB(CURRENT_DATE(), INTERVAL 7 DAY) AS STRING), '-', '');

WITH
intraday_data AS (
SELECT
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), 'America/Argentina/Buenos_Aires')) AS hora,
  CONCAT(device.web_info.hostname,
    CASE
    WHEN REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'https?://[^/]+([^?#]+)') LIKE '%/checkout%' THEN '/checkout'
    ELSE REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'https?://[^/]+([^?#]+)')
    END
  ) AS url,
  COUNT(*) AS q_eventos_intraday
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_intraday_*`
WHERE _TABLE_SUFFIX = today_date
  AND event_name = 'page_view'
  AND device.web_info.hostname NOT LIKE 'd1j87gz586kiz2.cloudfront.net'
  GROUP BY 1, 2
),

week_7_data AS (
SELECT
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), 'America/Argentina/Buenos_Aires')) AS hora,
  CONCAT(device.web_info.hostname,
    CASE
    WHEN REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'https?://[^/]+([^?#]+)') LIKE '%/checkout%' THEN '/checkout'
    ELSE REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'https?://[^/]+([^?#]+)')
    END
  ) AS url,
  COUNT(*) AS q_eventos_last_week
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX = last_week_date
  AND event_name = 'page_view'
  AND device.web_info.hostname NOT LIKE 'd1j87gz586kiz2.cloudfront.net'
  GROUP BY 1, 2
)

SELECT
  PARSE_DATE("%Y%m%d", today_date) AS fecha,
  COALESCE(i.hora, l.hora) AS hora,
  COALESCE(i.url, l.url) AS url,
  COALESCE(i.q_eventos_intraday, 0) AS q_eventos_intraday,
  COALESCE(l.q_eventos_last_week, 0) AS q_eventos_week_7
FROM intraday_data AS i
FULL OUTER JOIN week_7_data AS l
  ON i.hora = l.hora AND i.url = l.url
ORDER BY hora DESC;



SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_",(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') AS section, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') AS action,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') AS screen_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  device.web_info.hostname as hostname,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  COUNT(event_name) AS event_count
FROM `teco-prod-datalake-8f6a.analytics_330221075.events_intraday_*`
WHERE device.web_info.hostname = 'www.personal.com.ar'
GROUP BY fecha, hora, user_pseudo_id, session_id, screen_name, hostname, device_category,device_brand,device_model,event_name, component, element, page_location, section, action