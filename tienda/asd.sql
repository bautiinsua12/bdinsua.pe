WITH

  sesiones AS (
  SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  MIN(PARSE_DATETIME('%Y-%m-%d %H:%M:%S',FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03'))) AS fecha_hora_de_sesion,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'add_shipping_info'
  GROUP BY fecha, session_id
),

  -- Clicks en metodo de pago: fecha, session, timestamp y valor del click
clicks AS (
SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S',FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_hora_click,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS click_mp
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'form_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'select'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'metodo de pago'),

  -- Errores: fecha, session, timestamp y concatenación de razón y mensaje
errores AS (
SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S',FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_hora_error,
  user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
  CONCAT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason'),'-',(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')) AS error_concat 
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'error_web'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') IS NOT NULL
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%')

  SELECT
  s.session_id AS session_id,               
  c.fecha_hora_click AS fecha_hora_click,
  c.click_mp AS click_mp,
  e.fecha_hora_error AS fecha_hora_error, 
  e.error_concat as error            
FROM sesiones s
LEFT JOIN clicks c
  ON s.session_id = c.session_id
LEFT JOIN errores e
  oN s.session_id = e.session_id
ORDER BY
  s.session_id desc;




  -------------------------------------------


WITH
  -- Todos los clicks de método de pago
  clicks AS (
    SELECT user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
    PARSE_DATETIME("%Y-%m-%d %H:%M:%S",FORMAT_TIMESTAMP("%Y-%m-%d %H:%M:%S",TIMESTAMP_MICROS(event_timestamp),"-03")) AS fecha_hora_click,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS click_mp
    FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
    WHERE device.web_info.hostname = "tienda.personal.com.ar"
    AND event_name = "form_interaction" 
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = "action") = "select" 
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = "component") = "metodo de pago"
  ),

  -- Todos los errores de método de pago
  errores AS (
    SELECT
    user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
    PARSE_DATETIME("%Y-%m-%d %H:%M:%S",FORMAT_TIMESTAMP("%Y-%m-%d %H:%M:%S",TIMESTAMP_MICROS(event_timestamp),"-03")) AS fecha_hora_error,
    CONCAT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = "error_reason"),"-",(SELECT value.string_value FROM UNNEST(event_params) WHERE key = "error_message")) AS error_concat
    FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250630`
    WHERE device.web_info.hostname = "tienda.personal.com.ar"
    AND event_name = "error_web"
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = "error_reason") IS NOT NULL
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = "page_location") LIKE "%checkout%"
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = "page_location") LIKE "%payment%"
  ),

  ultimo_click_mp AS (
    SELECT
    session_id,
    click_mp,
    MAX(fecha_hora_click) AS fecha_hora_click
    FROM clicks
    GROUP BY session_id, click_mp
  ),

  -- Por cada sesión con error, elegir el click más cercano *antes* del error
  error_click AS (
    SELECT
    e.session_id,
    c.click_mp,
    e.error_concat
    FROM errores e
    LEFT JOIN ultimo_click_mp c
    ON e.session_id       = c.session_id AND c.fecha_hora_click <= e.fecha_hora_error
    QUALIFY ROW_NUMBER() OVER (PARTITION BY e.session_id ORDER BY c.fecha_hora_click DESC) = 1
  )

SELECT
  ul.session_id AS session_id,
  ul.click_mp AS click_metodo_pago,
  ec.error_concat AS error
FROM ultimo_click_mp ul

LEFT JOIN error_click ec
  ON ul.session_id = ec.session_id AND ul.click_mp = ec.click_mp

WHERE
  ul.session_id NOT IN (SELECT session_id FROM errores) OR ec.click_mp IS NOT NULL

ORDER BY
  ul.session_id DESC,
  ul.click_mp;

