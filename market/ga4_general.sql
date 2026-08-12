
FECHA SALIDA DE MRKTPLACE 22 DE DICIEMBRE 2025

----------------------------
GENERAL GA4
----------------------------
  
DECLARE v_fecha_inicio STRING DEFAULT '20251222'; 
DECLARE v_fecha_fin STRING DEFAULT '20260106';
  
CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_General_GA4 AS (

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) AS session_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  geo.city AS city,
  geo.region AS region,
  device.web_info.hostname AS hostname,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'previous_step_checkout') AS previous_step_checkout, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'step_checkout') AS step_checkout,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'evento_2') AS evento_2,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'previous_event') AS previous_event,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'pageCategory') AS pageCategory,
  event_name,
  COUNT(*) AS event_count,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
GROUP BY 
  fecha,
  hora,
  hostname,
  device_model,
  device_category,
  device_brand,
  previous_step_checkout,
  step_checkout,
  evento_2,
  pageCategory,
  previous_event,
  page_referrer, 
  session_id, 
  id_cliente,
  page_location, 
  event_name, 
  user_pseudo_id, 
  city,
  session_source,
  session_medium,
  session_campaign,
  region
)




----------------------------
GENERAL GA4 - PROGRAMADA
----------------------------
DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY) AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY) AS STRING), '-', '');

#ELIMINO DATOS REPETIDOS
DELETE FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_General_GA4`
where fecha >= yesterday_date3 AND fecha <= yesterday_date;

#INSERTO EN LA TABLA ORIGINAL
INSERT INTO `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_General_GA4`


WITH
events_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  user_properties,
  items,
  device,
  geo,
  ecommerce,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
),

intraday_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  user_properties,
  items,
  device,
  geo,
  ecommerce,
  CAST(NULL AS STRING) AS session_source,
  CAST(NULL AS STRING) AS session_medium,
  CAST(NULL AS STRING) AS session_campaign
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_intraday_*`
WHERE _TABLE_SUFFIX = previous_date
  AND NOT EXISTS (
  SELECT 1
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX = previous_date
  )
),

source_data AS (
SELECT * FROM events_data
  UNION ALL
SELECT * FROM intraday_data
),

base_table AS (
  SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) AS session_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  session_source,
  session_medium,
  session_campaign,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  geo.city AS city,
  geo.region AS region,
  device.web_info.hostname AS hostname,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'previous_step_checkout') AS previous_step_checkout, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'step_checkout') AS step_checkout,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'evento_2') AS evento_2,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'previous_event') AS previous_event,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'pageCategory') AS pageCategory,
  event_name,
  COUNT(*) AS event_count,
FROM source_data
WHERE device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
GROUP BY 
  fecha,
  hora,
  hostname,
  device_model,
  device_category,
  device_brand,
  previous_step_checkout,
  step_checkout,
  evento_2,
  pageCategory,
  previous_event,
  page_referrer, 
  session_id, 
  id_cliente,
  page_location, 
  event_name, 
  user_pseudo_id, 
  city,
  session_source,
  session_medium,
  session_campaign,
  region
)

SELECT * FROM base_table

