
DECLARE v_fecha_inicio STRING DEFAULT '20260701'; 
DECLARE v_fecha_fin STRING DEFAULT '20260731'; 
  
  
  SELECT 
    --DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
    count(distinct user_pseudo_id) as usuarios,
    count(distinct CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS session_id,
    count(distinct ecommerce.transaction_id) AS transaction_id 
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`,
    UNNEST(items) AS items 
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
    AND device.web_info.hostname = 'www.personal.com.ar' 
    AND ((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%https://www.personal.com.ar/tienda%'
    OR (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%https://www.personal.com.ar/cart%'
    OR (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%https://www.personal.com.ar/checkout%'
    OR (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%https://www.personal.com.ar/hotsale%'
    OR (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%https://www.personal.com.ar/cybermonday%')
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%flow/checkou%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%portabilidad/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/plan%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%mobile%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%webview%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/fan%'
    AND event_name = 'purchase' 
    AND ecommerce.transaction_id IS NOT NULL 
    AND ecommerce.transaction_id <> '(not set)' 