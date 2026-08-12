
----------- REAL TIME 1 -----------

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
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  COUNT(*) AS q_eventos
FROM `teco-prod-datalake-8f6a.analytics_330221075.events_intraday_*`
WHERE device.web_info.hostname = 'personal.com.ar'
AND  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%/tech%'
GROUP BY fecha, hora, user_pseudo_id, session_id, screen_name, device_category,device_brand,device_model,event_name, component, element, page_location, section, action





---- DIA CERRADO -----



--- CREACION DE TABLA ---

DECLARE v_fecha_inicio STRING DEFAULT '20251215'; 
DECLARE v_fecha_fin STRING DEFAULT '20260629'; 

CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Personal_Tech_General AS (

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires")) AS hora,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  event_timestamp,
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_", COALESCE(CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING), "0")) AS session_id,
  event_name,
  MAX((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'session_engaged')) AS session_engaged,
  SUM((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'engagement_time_msec')) / 1000 AS engagement_time_sec,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') AS section, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') AS action,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') AS screen_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  device.web_info.hostname AS hostname,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  geo.city AS city,
  geo.region AS region,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
  COUNT(*) AS event_count,
  (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'percent_scrolled') AS percent_scrolled
FROM `teco-prod-datalake-8f6a.analytics_330221075.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND REGEXP_CONTAINS((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'/tech')
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY ALL
)



------- QUERY PROGRAMADA -----



DECLARE v_fecha_inicio STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -3 AS STRING), "-",""); 
DECLARE v_fecha_fin STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -1 AS STRING), "-",""); 

DELETE FROM telecom-bq.TEMP_Bauti_e4.Personal_Tech_General  WHERE fecha BETWEEN CURRENT_DATE() -3 AND CURRENT_DATE() -1; 

INSERT INTO telecom-bq.TEMP_Bauti_e4.Personal_Tech_General

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_",COALESCE(CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING),"0")) AS session_id,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') AS section, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') AS action,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') AS screen_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  device.web_info.hostname AS hostname,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
  COUNT(*) AS event_count
FROM `teco-prod-datalake-8f6a.analytics_330221075.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND REGEXP_CONTAINS((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'),r'/tech')
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY
  fecha,
  hora,
  user_pseudo_id,
  session_id,
  event_name,
  element,
  section,
  action,
  component,
  screen_name,
  page_location,
  hostname,
  device_category,
  device_brand,
  device_model,
  session_source,
  session_medium,
  session_campaign





SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_",COALESCE(CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING),"0")) AS session_id,
  event_name,
  MAX((SELECT value.string_value FROM unnest(event_params) WHERE key = 'session_engaged')) AS session_engaged,
  SUM((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'engagement_time_msec')) / 1000 AS engagement_time_sec,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') AS section, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') AS action,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') AS screen_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  device.web_info.hostname AS hostname,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  geo.city AS city,
  geo.region AS region,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
  COUNT(*) AS event_count
FROM `teco-prod-datalake-8f6a.analytics_330221075.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260527' AND '20260527'
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND REGEXP_CONTAINS((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'),r'/tech')
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) NOT LIKE '%iniciar sesion%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) NOT LIKE '%mi personal%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) NOT LIKE '%individuos%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) NOT LIKE '%pymes%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) NOT LIKE '%grandes empresas%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) NOT LIKE '%institucional%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component')) NOT LIKE '%segmentador%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component')) NOT LIKE '%menu usuario%'
GROUP BY ALL




