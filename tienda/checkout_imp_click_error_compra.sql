
-- Sesiones en step 3 

  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'add_shipping_info'
  GROUP BY ALL

-- Sesiones con impresion de metodo de pago

  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS impresion_mp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'impression'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'

-- Sesiones con click en metodo de pago

  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS click_mp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'form_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'select'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'

 -- Sesiones con error y en que momento ocurrio

  SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') AS error_reason,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message') AS error_message
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'error_web'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') IS NOT NULL
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  group by fecha, event_timestamp, fecha_y_hora_del_evento, session_id, error_reason, error_message
  order by session_id DESC

-- Sesiones con compra 

  SELECT PARSE_DATE("%Y%m%d", event_date) AS fecha, 
  user_pseudo_id||(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id, 
  ecommerce.transaction_id AS transaction_id 
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`, 
  UNNEST(items) AS items 
  WHERE device.web_info.hostname = 'tienda.personal.com.ar' 
  AND event_name = 'purchase' 
  AND ecommerce.transaction_id IS NOT NULL 
  AND ecommerce.transaction_id <> '(not set)' 
  AND items.item_category LIKE '%producto%' 
  GROUP BY ALL
  


------------------------- QUERY: TRAE LAS SESIONES QUE TUVIERON IMPRESIONES, CLICKS, ERRORES (CON ULTIMO CLICK EN MP) Y SI COMPRO O NO ---------------------------

DECLARE v_fecha_inicio STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -3 AS STRING), "-",""); 
DECLARE v_fecha_fin STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -1 AS STRING), "-",""); 

DELETE FROM telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Personalizacion WHERE fecha BETWEEN CURRENT_DATE() -3 AND CURRENT_DATE() -1; 

INSERT INTO telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Personalizacion 



WITH 

impresiones AS (
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS impresion_mp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250709`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'impression'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
),

click_mp AS (
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS click_mp,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_click
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250709`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'form_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'select'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
),

compras AS(
  SELECT PARSE_DATE("%Y%m%d", event_date) AS fecha, 
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id, 
  ecommerce.transaction_id AS transaction_id 
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250709`, 
  UNNEST(items) AS items 
  WHERE device.web_info.hostname = 'tienda.personal.com.ar' 
  AND event_name = 'purchase' 
  AND ecommerce.transaction_id IS NOT NULL 
  AND ecommerce.transaction_id <> '(not set)' 
  AND items.item_category LIKE '%producto%' 
  GROUP BY fecha, session_id, transaction_id
),

errores AS (
  SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') AS error_reason,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message') AS error_message,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_error
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250709`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'error_web'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') IS NOT NULL
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
),

ultima_impresion_metodo_de_pago AS (
  SELECT 
  fecha,
  session_id,
  impresion_mp,
  fecha_y_hora_click
  FROM (
  SELECT *,
  ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY fecha_y_hora_click DESC) AS rn
  FROM click_mp
  )
  WHERE rn = 1
),

ultimo_click_metodo_de_pago AS (
  SELECT 
  fecha,
  session_id,
  click_mp,
  fecha_y_hora_click
  FROM (
  SELECT *,
  ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY fecha_y_hora_click DESC) AS rn
  FROM click_mp
  )
  WHERE rn = 1
),

ultimo_error AS (
  SELECT 
    fecha,
    session_id,
    error_reason || " - " || error_message AS error,
    fecha_y_hora_error
  FROM (
    SELECT *,
    ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY fecha_y_hora_error DESC) AS rn
    FROM errores
  )
  WHERE rn = 1
)


SELECT
  i.fecha,
  i.session_id,
  i.impresion_mp,
  uc.click_mp,
  ue.error
FROM impresiones i
LEFT JOIN ultimo_click_metodo_de_pago uc
  ON i.fecha = uc.fecha 
  AND i.session_id = uc.session_id
LEFT JOIN ultimo_error ue
  ON i.fecha = ue.fecha 
  AND i.session_id = ue.session_id
LEFT JOIN compras c
  ON i.fecha = c.fecha 
  AND i.session_id = c.session_id
WHERE c.session_id IS NULL



--------- NUEVA QUERY ARMADA CON IVI --------------------

-- Impresion y seleccion de metodo de pago, si hubo error y si la sesión tuvo una venta - TIENDA PERSONAL

DECLARE v_fecha_inicio_ga STRING DEFAULT '20250601';
DECLARE v_fecha_fin_ga STRING DEFAULT '20250630';

WITH data_ga AS (

  -- Impresiones
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  1 as event_order,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'impression'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  GROUP BY ALL

  UNION ALL

  --Seleccion metodo de pago exc. cuotas en mi factura
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  2 as event_order,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'form_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'select'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') <> 'cuotas en mi factura'
  GROUP BY ALL

  UNION ALL

  --Selección metodo de pago solo cuotas en mi factura
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  2 as event_order,
  "form_interaction" as event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'ui_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'click'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') = 'cuotas en mi factura'
  GROUP BY ALL


  UNION ALL

  --Errores
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  3 as event_order,
  event_name,
  CONCAT(
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason'),
    " - ",
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')
  ) AS event_detail,
  event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'error_web'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') IS NOT NULL
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  GROUP BY ALL

  UNION ALL

  --Compras
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  4 as event_order,
  event_name,
  ecommerce.transaction_id AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`, 
  UNNEST(items) AS items 
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar' 
  AND event_name = 'purchase' 
  AND ecommerce.transaction_id IS NOT NULL 
  AND ecommerce.transaction_id <> '(not set)' 
  AND items.item_category LIKE '%producto%' 
  GROUP BY ALL

)
,
data_ga_group AS (
  select 
    *
  from data_ga
  group by all
)
,
data_ga_rnk AS (
  select
    *,
    ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_timestamp ASC, event_order ASC) AS rnk
  from data_ga_group
)
,
data_ga_impression AS (
  select
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as metodos_pago_disponibles,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 1
)
,
data_ga_interaction AS (
  select
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as metodos_pago_seleccionado,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 2
)
,
data_ga_error AS (
  select 
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as metodos_pago_error,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 3
)
,
data_ga_purchase AS (
  select 
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as tecoorder_id,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 4
)
,
data_ga_unificada AS (
  select 
    gaim.*,
    gain.rnk,
    gain.metodos_pago_seleccionado,
    gaer.rnk,
    gaer.metodos_pago_error,
    gapu.tecoorder_id,
  from data_ga_impression as gaim
  left join data_ga_interaction as gain on (gaim.session_id = gain.session_id and gaim.event_order = (gain.event_order -1) and gaim.rnk = (gain.rnk -1))
  left join data_ga_error as gaer on (gain.session_id = gaer.session_id and gain.event_order = (gaer.event_order -1) and gain.rnk = (gaer.rnk - 1))
  left join data_ga_purchase as gapu on (gaim.session_id = gapu.session_id and gain.event_order = (gapu.event_order -2) and gaim.rnk < gapu.rnk)
  group by all
)
select 
  fecha,
  session_id,
  user_pseudo_id,
  metodos_pago_disponibles,
  metodos_pago_seleccionado,
  metodos_pago_error,
  tecoorder_id
from data_ga_unificada
group by all
;




---------------------------------------------------------
-- Query para obtener las sesiones que tuvieron impresiones, clicks, errores y compras en el checkout de Tienda Personal
---------------------------------------------------------

WITH data_ga AS (

  -- Impresiones
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    1 as event_order,
    event_name,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
    MIN(event_timestamp) as event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250718' AND '20250718'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'impression'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail

  UNION ALL

  -- Selección método de pago excl. cuotas en mi factura
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    2 as event_order,
    event_name,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250718' AND '20250718'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'form_interaction'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'select'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') <> 'cuotas en mi factura'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

  UNION ALL

  -- Selección método de pago solo cuotas en mi factura
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    2 as event_order,
    'form_interaction' as event_name,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250718' AND '20250718'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'ui_interaction'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'click'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') = 'cuotas en mi factura'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

  UNION ALL

  -- Errores
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    3 as event_order,
    event_name,
    CONCAT(
      (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason'),
      " - ",
      (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')
    ) AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250718' AND '20250718'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'error_web'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') IS NOT NULL
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

  UNION ALL

  -- Compras
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    4 as event_order,
    event_name,
    ecommerce.transaction_id AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`, 
    UNNEST(items) AS items 
  WHERE _TABLE_SUFFIX BETWEEN '20250718' AND '20250718'
    AND device.web_info.hostname = 'tienda.personal.com.ar' 
    AND event_name = 'purchase' 
    AND ecommerce.transaction_id IS NOT NULL 
    AND ecommerce.transaction_id <> '(not set)' 
    AND items.item_category LIKE '%producto%' 
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

),
data_ga_group AS (
  SELECT * FROM data_ga GROUP BY fecha, session_id, user_pseudo_id, event_order, event_name, event_detail, event_timestamp
),
data_ga_rnk AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_timestamp ASC, event_order ASC) AS rnk
  FROM data_ga_group
),
data_ga_impression AS (
  SELECT
    fecha, session_id, user_pseudo_id, event_detail as metodos_pago_disponibles, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 1
),
data_ga_interaction AS (
  SELECT
    fecha, session_id, user_pseudo_id, event_detail as metodos_pago_seleccionado, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 2
),
data_ga_error AS (
  SELECT 
    fecha, session_id, user_pseudo_id, event_detail as metodos_pago_error, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 3
),
data_ga_purchase AS (
  SELECT 
    fecha, session_id, user_pseudo_id, event_detail as tecoorder_id, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 4
),
data_ga_unificada AS (
  SELECT 
    gaim.*,
    gain.rnk as rnk_interaction,
    gain.metodos_pago_seleccionado,
    gaer.rnk as rnk_error,
    gaer.metodos_pago_error,
    gapu.tecoorder_id
  FROM data_ga_impression as gaim
  LEFT JOIN data_ga_interaction as gain ON (gaim.session_id = gain.session_id AND gaim.event_order = (gain.event_order -1) AND gaim.rnk = (gain.rnk -1))
  LEFT JOIN data_ga_error as gaer ON (gain.session_id = gaer.session_id AND gain.event_order = (gaer.event_order -1) AND gain.rnk = (gaer.rnk - 1))
  LEFT JOIN data_ga_purchase as gapu ON (gaim.session_id = gapu.session_id AND gain.event_order = (gapu.event_order -2) AND gaim.rnk < gapu.rnk)
)
SELECT 
  fecha,
  session_id,
  user_pseudo_id,
  metodos_pago_disponibles,
  metodos_pago_seleccionado,
  metodos_pago_error,
  tecoorder_id
FROM data_ga_unificada

/*
-- Para ver el orden de eventos y detalles de cada evento
SELECT 
  fecha,
  session_id,
  user_pseudo_id,
  event_order,
  event_name,
  event_detail,
  event_timestamp,
  rnk
FROM data_ga_rnk
*/





---------------------------------------------------------------
-- Query para ver el orden de los eventos y detalles de cada evento
---------------------------------------------------------------


WITH data_ga AS (

  -- Impresiones
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    1 as event_order,
    event_name,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
    MIN(event_timestamp) as event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250607' AND '20250607'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'impression'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail

  UNION ALL

  -- Selección método de pago excl. cuotas en mi factura
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    2 as event_order,
    event_name,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250607' AND '20250607'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'form_interaction'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'select'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') <> 'cuotas en mi factura'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

  UNION ALL

  -- Selección método de pago solo cuotas en mi factura
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    2 as event_order,
    'form_interaction' as event_name,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250607' AND '20250607'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'ui_interaction'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'click'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') = 'cuotas en mi factura'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

  UNION ALL

  -- Errores
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    3 as event_order,
    event_name,
    CONCAT(
      (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason'),
      " - ",
      (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')
    ) AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20250607' AND '20250607'
    AND device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'error_web'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') IS NOT NULL
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

  UNION ALL

  -- Compras
  SELECT
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    user_pseudo_id,
    4 as event_order,
    event_name,
    ecommerce.transaction_id AS event_detail,
    event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`, 
    UNNEST(items) AS items 
  WHERE _TABLE_SUFFIX BETWEEN '20250607' AND '20250607'
    AND device.web_info.hostname = 'tienda.personal.com.ar' 
    AND event_name = 'purchase' 
    AND ecommerce.transaction_id IS NOT NULL 
    AND ecommerce.transaction_id <> '(not set)' 
    AND items.item_category LIKE '%producto%' 
  GROUP BY fecha, session_id, user_pseudo_id, event_name, event_detail, event_timestamp

),
data_ga_group AS (
  SELECT * FROM data_ga GROUP BY fecha, session_id, user_pseudo_id, event_order, event_name, event_detail, event_timestamp
),
data_ga_rnk AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_timestamp ASC, event_order ASC) AS rnk
  FROM data_ga_group
),
data_ga_impression AS (
  SELECT
    fecha, session_id, user_pseudo_id, event_detail as metodos_pago_disponibles, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 1
),
data_ga_interaction AS (
  SELECT
    fecha, session_id, user_pseudo_id, event_detail as metodos_pago_seleccionado, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 2
),
data_ga_error AS (
  SELECT 
    fecha, session_id, user_pseudo_id, event_detail as metodos_pago_error, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 3
),
data_ga_purchase AS (
  SELECT 
    fecha, session_id, user_pseudo_id, event_detail as tecoorder_id, rnk, event_order
  FROM data_ga_rnk 
  WHERE event_order = 4
),
data_ga_unificada AS (
  SELECT 
    gaim.*,
    gain.rnk as rnk_interaction,
    gain.metodos_pago_seleccionado,
    gaer.rnk as rnk_error,
    gaer.metodos_pago_error,
    gapu.tecoorder_id
  FROM data_ga_impression as gaim
  LEFT JOIN data_ga_interaction as gain ON (gaim.session_id = gain.session_id AND gaim.event_order = (gain.event_order -1) AND gaim.rnk = (gain.rnk -1))
  LEFT JOIN data_ga_error as gaer ON (gain.session_id = gaer.session_id AND gain.event_order = (gaer.event_order -1) AND gain.rnk = (gaer.rnk - 1))
  LEFT JOIN data_ga_purchase as gapu ON (gaim.session_id = gapu.session_id AND gain.event_order = (gapu.event_order -2) AND gaim.rnk < gapu.rnk)
)

SELECT 
  fecha,
  session_id,
  user_pseudo_id,
  event_order,
  event_name,
  event_detail,
  event_timestamp,
  rnk
FROM data_ga_rnk
where user_pseudo_id = '352549001.1749251505'




----------------------------------------------------------------


-- Impresion y seleccion de metodo de pago, si hubo error y si la sesión tuvo una venta - TIENDA PERSONAL

DECLARE v_fecha_inicio_ga STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -3 AS STRING), "-",""); 
DECLARE v_fecha_fin_ga STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -1 AS STRING), "-",""); 

DELETE FROM telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Errores_Pago  WHERE fecha BETWEEN CURRENT_DATE() -3 AND CURRENT_DATE() -1; 

INSERT INTO telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Errores_Pago 


WITH data_ga AS (

  -- Impresiones
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  1 as event_order,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'impression'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  GROUP BY ALL

  UNION ALL

  --Seleccion metodo de pago exc. cuotas en mi factura
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  2 as event_order,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'form_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'select'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') <> 'cuotas en mi factura'
  GROUP BY ALL

  UNION ALL

  --Selección metodo de pago solo cuotas en mi factura
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  2 as event_order,
  "form_interaction" as event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'ui_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'click'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') = 'cuotas en mi factura'
  GROUP BY ALL


  UNION ALL

  --Errores
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  3 as event_order,
  event_name,
  CONCAT(
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason'),
    " - ",
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')
  ) AS event_detail,
  event_timestamp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'error_web'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') IS NOT NULL
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  GROUP BY ALL

  UNION ALL

  --Compras
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  4 as event_order,
  event_name,
  ecommerce.transaction_id AS event_detail,
  event_timestamp,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`, 
  UNNEST(items) AS items 
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
  AND device.web_info.hostname = 'tienda.personal.com.ar' 
  AND event_name = 'purchase' 
  AND ecommerce.transaction_id IS NOT NULL 
  AND ecommerce.transaction_id <> '(not set)' 
  AND items.item_category LIKE '%producto%' 
  GROUP BY ALL

)
,
data_ga_group AS (
  select 
    *
  from data_ga
  group by all
)
,
data_ga_rnk AS (
  select
    *,
    ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_timestamp ASC, event_order ASC) AS rnk
  from data_ga_group
)
,
data_ga_impression AS (
  select
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as metodos_pago_disponibles,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 1
)
,
data_ga_interaction AS (
  select
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as metodos_pago_seleccionado,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 2
)
,
data_ga_error AS (
  select 
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as metodos_pago_error,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 3
)
,
data_ga_purchase AS (
  select 
    fecha,
    session_id,
    user_pseudo_id,
    event_detail as tecoorder_id,
    rnk,
    event_order
  from data_ga_rnk 
  where event_order = 4
)
,
data_ga_unificada AS (
  select 
    gaim.*,
    gain.rnk,
    gain.metodos_pago_seleccionado,
    gaer.rnk,
    gaer.metodos_pago_error,
    gapu.tecoorder_id,
  from data_ga_impression as gaim
  -- Une la impresión con la selección de método de pago. Se usa -1 en event_order y rnk para asegurarse de que la selección ocurrió justo después de la impresión.
  left join data_ga_interaction as gain on (gaim.session_id = gain.session_id and gaim.event_order = (gain.event_order -1) and gaim.rnk = (gain.rnk -1))
  -- Une la selección con un posible error que ocurrió justo después. También se valida con -1 en event_order y rnk para mantener la secuencia cronológica.
  left join data_ga_error as gaer on (gain.session_id = gaer.session_id and gain.event_order = (gaer.event_order -1) and gain.rnk = (gaer.rnk - 1))
  -- Une la impresión con una compra que ocurrió después de la selección. Se usa -2 en event_order porque entre selección (2) y compra (4) puede haber un error (3) en el medio. Se valida que rnk de impresión sea menor que el de compra, para evitar uniones desordenadas.
  left join data_ga_purchase as gapu on (gaim.session_id = gapu.session_id and gain.event_order = (gapu.event_order -2) and gaim.rnk < gapu.rnk)
  group by all
)
select 
  fecha,
  session_id,
  user_pseudo_id,
  metodos_pago_disponibles,
  metodos_pago_seleccionado,
  metodos_pago_error,
  tecoorder_id
from data_ga_unificada
group by all

