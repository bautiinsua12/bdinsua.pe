FECHA SALIDA DE MRKTPLACE 22 DE DICIEMBRE 2025

----------------------------
ITEMS GA4
----------------------------

DECLARE v_fecha_inicio STRING DEFAULT '20251222'; 
DECLARE v_fecha_fin STRING DEFAULT '20260106';
  
CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Items_GA4 AS (

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
  device.category AS device_category,
  geo.city AS city,
  event_name,
  items.item_id,
  items.item_name,
  items.item_brand,
  items.affiliation,
  items.item_variant,
  items.item_category,
  items.item_category2,
  items.item_category3,
  items.item_list_name,
  SUM(CASE WHEN event_name = 'view_item_list' THEN items.quantity ELSE 0 END) AS items_viewed_in_list,
  SUM(CASE WHEN event_name = 'select_item' THEN items.quantity ELSE 0 END) AS items_clicked_in_list,
  SUM(CASE WHEN event_name = 'view_item' THEN items.quantity ELSE 0 END) AS items_viewed,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity ELSE 0 END) AS items_purchased,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_list_price') AS item_list_price,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_regular_price') AS item_regular_price,
  (SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_regular_discount') AS item_regular_discount,
  COALESCE((SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount'),
    CAST((SELECT value.double_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING),
    CAST((SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING)
  ) AS item_ct_discount,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_delivery_price') AS item_delivery_price,
  SUM(items.item_revenue) AS item_revenue,
  MAX(ecommerce.purchase_revenue) AS purchase_revenue,
  ecommerce.transaction_id AS transaction_id,
  COUNT(*) AS event_count
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
GROUP BY
  fecha,
  hora,
  user_pseudo_id,
  event_name,
  session_id,
  id_cliente,
  page_location,
  page_referrer,
  session_source,
  session_medium,
  session_campaign,
  device_category,
  city,
  item_id,
  item_name,
  item_brand,
  affiliation,
  item_variant,
  item_category,
  item_category2,
  item_category3,
  item_list_name,
  item_list_price,
  item_regular_price,
  item_regular_discount,
  item_ct_discount,
  item_delivery_price,
  transaction_id
)





----------------------------
ITEMS GA4 - PROGRAMADA
----------------------------


DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY) AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY) AS STRING), '-', '');

#ELIMINO DATOS REPETIDOS
DELETE FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Items_GA4`
where fecha >= yesterday_date3 AND fecha <= yesterday_date;

#INSERTO EN LA TABLA ORIGINAL
INSERT INTO `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Items_GA4`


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
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  session_source,
  session_medium,
  session_campaign,
  device.category AS device_category,
  geo.city AS city,
  event_name,
  items.item_id,
  items.item_name,
  items.item_brand,
  items.affiliation,
  items.item_variant,
  items.item_category,
  items.item_category2,
  items.item_category3,
  items.item_list_name,
  SUM(CASE WHEN event_name = 'view_item_list' THEN items.quantity ELSE 0 END) AS items_viewed_in_list,
  SUM(CASE WHEN event_name = 'select_item' THEN items.quantity ELSE 0 END) AS items_clicked_in_list,
  SUM(CASE WHEN event_name = 'view_item' THEN items.quantity ELSE 0 END) AS items_viewed,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity ELSE 0 END) AS items_purchased,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_list_price') AS item_list_price,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_regular_price') AS item_regular_price,
  (SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_regular_discount') AS item_regular_discount,
  COALESCE((SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount'),
    CAST((SELECT value.double_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING),
    CAST((SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING)
  ) AS item_ct_discount,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_delivery_price') AS item_delivery_price,
  SUM(items.item_revenue) AS item_revenue,
  MAX(ecommerce.purchase_revenue) AS purchase_revenue,
  ecommerce.transaction_id AS transaction_id,
  COUNT(*) AS event_count
FROM source_data
LEFT JOIN UNNEST(items) AS items
WHERE device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
GROUP BY
  fecha,
  hora,
  user_pseudo_id,
  event_name,
  session_id,
  id_cliente,
  page_location,
  page_referrer,
  session_source,
  session_medium,
  session_campaign,
  device_category,
  city,
  item_id,
  item_name,
  item_brand,
  affiliation,
  item_variant,
  item_category,
  item_category2,
  item_category3,
  item_list_name,
  item_list_price,
  item_regular_price,
  item_regular_discount,
  item_ct_discount,
  item_delivery_price,
  transaction_id
)

SELECT * FROM base_table



