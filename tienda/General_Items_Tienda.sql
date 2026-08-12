

---- GENERAL ----

DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY) AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY) AS STRING), '-', '');

#ELIMINO DATOS REPETIDOS
DELETE FROM `telecom-bq.TEMP_eCommerce_Digitas_DS.Digitas_Analytics_Ecommerce_General`
where event_date >= yesterday_date3 AND event_date <= yesterday_date;

#INSERTo EN LA TABLA ORIGINAL
INSERT INTO `telecom-bq.TEMP_eCommerce_Digitas_DS.Digitas_Analytics_Ecommerce_General`

WITH
events_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  items,
  device,
  geo,
  ecommerce,
  collected_traffic_source.manual_source,
  collected_traffic_source.manual_medium,
  collected_traffic_source.manual_campaign_name
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
),

intraday_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  items,
  device,
  geo,
  ecommerce,
  "" AS manual_source,
  "" AS manual_medium,
  "" AS manual_campaign_name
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
  user_pseudo_id,
  CONCAT(user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
  (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id_2,
  FARM_FINGERPRINT(CONCAT(user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id'),(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_number'))) AS session_id_3,
  COALESCE(manual_source, "") AS manual_source,
  COALESCE(manual_medium, "") AS manual_medium,
  COALESCE(manual_campaign_name, "") AS manual_campaign,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'[^?]*') AS full_page_url,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer'), r'[^?]*') AS page_referrer,
  MAX((SELECT value.string_value FROM unnest(event_params) WHERE key = 'session_engaged')) AS session_engaged,
  SUM((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'engagement_time_msec')) / 1000 AS engagement_time_sec,
  geo.city AS city,
  geo.region AS region,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'operation_name') AS operation_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS component2,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component3') AS component3,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') AS action,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') AS screen_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm_hit') AS crm_hit,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS crm,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type') AS payment_type,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_instalments') AS payment_instalments,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'promotion_name') AS promotion_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'creative_name') AS creative_name,
  CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'creative_slot') AS STRING) AS creative_slot,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'operation_category') AS operation_category,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'shipping_province') AS shipping_province,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') AS section,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message') AS error_message,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_code') AS error_code,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') AS error_reason,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'q_icn') AS q_icn,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'q_ici') AS q_ici,
  (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'q_quantity') AS q_quantity,
  (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'operation_step') AS operation_step,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'search_term') AS search_term,
  (SELECT value.double_value FROM UNNEST(items.item_params) WHERE key = 'item_personal_protection_price') AS personal_protection_price,
  (SELECT value.string_value FROM UNNEST(items.item_params) WHERE key = 'item_personal_protection') AS personal_protection,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card') AS payment_card,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_type') AS error_type,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'financial_promo') AS financial_promo,
  SAFE_CAST(`telecom-bq.funciones.ga4_params`('dni', event_params).string_value AS STRING) AS dni_hasheado,
  SAFE_CAST(`telecom-bq.funciones.ga4_params`('telephone', event_params).string_value AS STRING)  AS linea_hasheado,
  CAST(DATE_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS DATE) AS event_date,
  event_name, 
  COUNT(event_name) AS event_count,
  SUM(ecommerce.purchase_revenue) AS revenue,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') AS variant,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'feature') AS feature,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'tipo_moneda') AS tipo_moneda,
  COALESCE(CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'cotiz_teco') AS FLOAT64),
  (SELECT value.float_value FROM UNNEST(event_params) WHERE key = 'cotiz_teco'),
  CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'cotiz_teco') AS FLOAT64)) AS cotiz_teco,
  COALESCE(CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'total_usd') AS FLOAT64),
  (SELECT value.float_value FROM UNNEST(event_params) WHERE key = 'total_usd'),
  CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'total_usd') AS FLOAT64)) AS total_usd
FROM source_data
LEFT JOIN UNNEST(items) AS items
GROUP BY event_date, device_category, device_brand, page_referrer, operation_name, session_id, session_id_2, session_id_3, full_page_url, event_name, payment_type, payment_instalments, user_pseudo_id, city, creative_name, creative_slot, promotion_name, component, component2, component3, element, action, screen_name, operation_category, shipping_province, section, crm_hit, crm, error_message, error_code, error_reason, q_icn, q_ici, q_quantity, operation_step, search_term, manual_source, manual_medium, manual_campaign, personal_protection_price, personal_protection, payment_card, error_type, financial_promo, region, dni_hasheado, linea_hasheado, variant, feature, tipo_moneda, cotiz_teco, total_usd
)

SELECT * FROM base_table;




--- QUERY ITEMS ---

DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY) AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY) AS STRING), '-', '');

DELETE FROM `telecom-bq.TEMP_eCommerce_Digitas_DS.Digitas_Analytics_Ecommece_Items`
where event_date >= yesterday_date3 AND event_date <= yesterday_date;

INSERT INTO `telecom-bq.TEMP_eCommerce_Digitas_DS.Digitas_Analytics_Ecommece_Items`

WITH
events_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  items,
  device,
  geo,
  ecommerce,
  collected_traffic_source.manual_source,
  collected_traffic_source.manual_medium,
  collected_traffic_source.manual_campaign_name
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
),

intraday_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  items,
  device,
  geo,
  ecommerce,
  "" AS manual_source,
  "" AS manual_medium,
  "" AS manual_campaign_name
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
  CAST(DATE_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS DATE) as event_date,
  event_name,
  CONCAT(user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
  (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id_2,
  FARM_FINGERPRINT(CONCAT(user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id'),(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_number'))) AS session_id_3,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'[^?]*') AS full_page_url,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer'), r'[^?]*') AS page_referrer,
  items.item_name AS item_name,
  items.item_variant AS item_variant,
  items.item_category AS item_category,
  items.item_id AS item_id,
  items.item_category2 AS item_category2,
  items.item_list_name AS item_list_name,
  device.category AS device_category,
  geo.city AS city,
  COALESCE(manual_source, "") AS manual_source, 
  COALESCE(manual_medium, "") AS manual_medium, 
  COALESCE(manual_campaign_name, "") AS manual_campaign, 
  ecommerce.transaction_id as transaction_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'operation_name')as operation_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')as element,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') as component,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') as component2,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component3') as component3,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') as action,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') as screen_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm_hit') as crm_hit,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') as crm,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type') as payment_type,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_instalments') as payment_instalments,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'promotion_name') as promotion_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'creative_name') as creative_name,
  (SELECT value.double_value FROM UNNEST(items.item_params) WHERE key = 'item_personal_protection_price') as personal_protection_price,
  (SELECT value.string_value FROM UNNEST(items.item_params) WHERE key = 'item_personal_protection') as personal_protection,
  SUM(CASE WHEN event_name = 'select_item' THEN items.quantity END) AS items_clicked_in_list,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity END) AS items_purchased,
  SUM(CASE WHEN event_name = 'view_item' THEN items.quantity END ) AS items_viewed,
  SUM(CASE WHEN event_name = 'view_item_list' THEN items.quantity END) AS items_viewed_in_list,
  SUM(items.item_revenue) AS item_revenue,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_list_price') as item_list_price,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_regular_price') as item_regular_price,
  (SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_regular_discount') as item_regular_discount,
  COALESCE((SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount'),
  CAST((SELECT value.double_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING),
  CAST((SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING)) AS item_ct_discount,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_delivery_price') as item_delivery_price,
  count(event_name) as event_count,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') AS variant,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card') as payment_card,
  CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'payment_extra_charges') AS INT64) AS payment_extra_charges,
  SUM(ecommerce.purchase_revenue) AS revenue,
  items.item_category3 AS item_category3,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'tipo_moneda') AS tipo_moneda,
  COALESCE(CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'cotiz_teco') AS FLOAT64),
  (SELECT value.float_value FROM UNNEST(event_params) WHERE key = 'cotiz_teco'),
  CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'cotiz_teco') AS FLOAT64)) AS cotiz_teco,
  COALESCE(CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'total_usd') AS FLOAT64),
  (SELECT value.float_value FROM UNNEST(event_params) WHERE key = 'total_usd'),
  CAST((SELECT value.double_value FROM UNNEST(event_params) WHERE key = 'total_usd') AS FLOAT64)) AS total_usd
FROM source_data
LEFT JOIN UNNEST(items) AS items
GROUP BY
  event_name, creative_name, promotion_name, session_id, session_id_2, session_id_3, event_date, full_page_url, page_referrer,
  item_name, item_variant, item_category, item_id, item_category2, item_list_name, device_category, city, operation_name, element,
  component, component2, component3, action, screen_name, crm_hit, crm, payment_type, payment_instalments, manual_source, manual_medium,
  manual_campaign, personal_protection, personal_protection_price, transaction_id, item_list_price, item_regular_price, item_regular_discount,
  item_ct_discount, item_delivery_price, variant, payment_card, payment_extra_charges, item_category3, tipo_moneda, cotiz_teco, total_usd
)

SELECT * FROM base_table;



----- QUERY DETAILS ----


DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY) AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY) AS STRING), '-', '');

DELETE FROM `telecom-bq.TEMP_eCommerce_Digitas_DS.Digitas_Analytics_Ecommerce_Details`
where event_date >= yesterday_date3 AND event_date <= yesterday_date;

INSERT INTO `telecom-bq.TEMP_eCommerce_Digitas_DS.Digitas_Analytics_Ecommerce_Details`

WITH
events_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  device,
  geo,
  collected_traffic_source.manual_source,
  collected_traffic_source.manual_medium,
  collected_traffic_source.manual_campaign_name
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
),

intraday_data AS (
SELECT
  event_timestamp,
  event_name,
  user_pseudo_id,
  event_params,
  device,
  geo,
  "" AS manual_source,
  "" AS manual_medium,
  "" AS manual_campaign_name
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

base_table AS(
  SELECT
  CAST(DATE_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS DATE) as event_date,
  user_pseudo_id,
  event_name,
  CONCAT(user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
  (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id_2,
  FARM_FINGERPRINT(CONCAT(user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id'),(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_number'))) AS session_id_3,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'[^?]*') AS full_page_url,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer'),    r'[^?]*') AS page_referrer,
  MAX((SELECT value.string_value FROM unnest(event_params) WHERE key = 'session_engaged')) AS session_engaged,
  SUM((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'engagement_time_msec')) / 1000 as engagement_time_sec,
  geo.city as city,
  geo.country as country,
  device.web_info.browser AS browser,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS mobile_model,
  device.operating_system AS operating_system,
  device.operating_system_version AS operating_system_version,
  device.category as device_category,
  COALESCE(manual_source, "") AS manual_source,
  COALESCE(manual_medium, "") AS manual_medium,
  COALESCE(manual_campaign_name, "") AS manual_campaign,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'operation_name') AS operation_name,
  device.language as language,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'achievement_id') AS achievement_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'ad_format') AS ad_format,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'ad_source_name') AS ad_source_name,
  count(event_name) as event_count
FROM source_data
GROUP BY event_date, user_pseudo_id,event_name, session_id,session_id_2,session_id_3, full_page_url, page_referrer, city, country, browser, device_brand, mobile_model, operating_system, operating_system_version, device_category,operation_name,language,ad_source_name,ad_format,achievement_id,manual_source,manual_medium,manual_campaign)

SELECT *
FROM base_table










-- TEMPLATE: Merge events_* + intraday_*

-- Ajustar según necesidad: dataset.table_destino y columnas en base_table

DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY) AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY) AS STRING), '-', '');

-- 1. Borrar últimos 3 días en la tabla destino
DELETE FROM `<DATASET>.<TABLE_DESTINO>`
WHERE event_date BETWEEN yesterday_date3 AND yesterday_date;

-- 2. Insertar datos normalizados
INSERT INTO `<DATASET>.<TABLE_DESTINO>`

WITH
-- Fuente principal: events_*
events_data AS (
  SELECT
    event_timestamp,
    event_name,
    user_pseudo_id,
    event_params,
    items,
    device,
    geo,
    ecommerce,
    collected_traffic_source.manual_source,
    collected_traffic_source.manual_medium,
    collected_traffic_source.manual_campaign_name
  FROM `<PROJECT>.<DATASET_ANALYTICS>.events_*`
  WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
),

-- Fuente secundaria: intraday_*
intraday_data AS (
  SELECT
    event_timestamp,
    event_name,
    user_pseudo_id,
    event_params,
    items,
    device,
    geo,
    ecommerce,
    "" AS manual_source,
    "" AS manual_medium,
    "" AS manual_campaign_name
  FROM `<PROJECT>.<DATASET_ANALYTICS>.events_intraday_*`
  WHERE _TABLE_SUFFIX = previous_date
  AND NOT EXISTS (
    SELECT 1
    FROM `<PROJECT>.<DATASET_ANALYTICS>.events_*`
    WHERE _TABLE_SUFFIX = previous_date
  )
),

-- Unión de fuentes
source_data AS (
  SELECT * FROM events_data
  UNION ALL
  SELECT * FROM intraday_data
),

--Editar este SELECT con las columnas específicas que se necesitan
base_table AS (
  SELECT
    CAST(DATE_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS DATE) AS event_date,
    user_pseudo_id,
    event_name,
    COALESCE(manual_source, "") AS manual_source,
    COALESCE(manual_medium, "") AS manual_medium,
    COALESCE(manual_campaign_name, "") AS manual_campaign,
    COUNT(event_name) AS event_count
  FROM source_data
  -- JOINS y UNNEST según necesidad
  GROUP BY event_date, user_pseudo_id, event_name, manual_source, manual_medium, manual_campaign
)

SELECT * FROM base_table;
