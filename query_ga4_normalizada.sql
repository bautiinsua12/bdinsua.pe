WITH base AS (
  SELECT
    *,
    TIMESTAMP_MICROS(event_timestamp) AS event_ts
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250611`
  WHERE event_name IN ('ui_interaction', 'impression', 'page_view', 'session_start')
    AND device.web_info.hostname = 'tienda.personal.com.ar'
)

SELECT  
event_name AS nombre_de_evento,
PARSE_DATE('%Y-%m-%d',FORMAT_TIMESTAMP('%Y-%m-%d',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_del_evento,
PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
COALESCE(
        SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'ecosystem') AS STRING),
        SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'ecosystem') AS STRING),
        SAFE_CAST((SELECT value.float_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'ecosystem') AS STRING),
        SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'ecosystem') AS STRING)) AS ecosystem,
COALESCE(
        SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'screen_name') AS STRING),
        SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'screen_name') AS STRING),
        SAFE_CAST((SELECT value.float_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'screen_name') AS STRING),
        SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'screen_name') AS STRING)) AS screen_name,
COALESCE(
        SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'section') AS STRING),
        SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'section') AS STRING),
        SAFE_CAST((SELECT value.float_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'section') AS STRING),
        SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'section') AS STRING)) AS section,
COALESCE(
        SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'component') AS STRING),
        SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'component') AS STRING),
        SAFE_CAST((SELECT value.float_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'component') AS STRING),
        SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'component') AS STRING)) AS component,
COALESCE(
        SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'element') AS STRING),
        SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'element') AS STRING),
        SAFE_CAST((SELECT value.float_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'element') AS STRING),
        SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'element') AS STRING)) AS element,
COALESCE(
        SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'action') AS STRING),
        SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'action') AS STRING),
        SAFE_CAST((SELECT value.float_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'action') AS STRING),
        SAFE_CAST((SELECT value.double_value FROM UNNEST(event_params) AS event_params WHERE event_params.key = 'action') AS STRING)) AS action,
traffic_source.name AS campana,
traffic_source.source AS fuente,
traffic_source.medium AS medio,
device.category AS categoria_de_dispositivo,
device.mobile_brand_name AS marca_del_dispositivo,
device.mobile_model_name AS modelo_del_dispositivo,
device.operating_system AS sistema_operativo,
device.operating_system_version AS version_del_sistema_operativo,
device.language AS lenguaje_del_dispositivo,
device.web_info.browser AS navegador,
device.web_info.browser_version AS version_del_navegador,
device.web_info.hostname AS nombre_de_host,
user_pseudo_id AS identificador_del_dispositivo,
SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS parametros WHERE parametros.key = 'ga_session_id') AS INTEGER) AS identificador_de_sesion,
SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) AS parametros WHERE parametros.key = 'engagement_time_msec') AS INTEGER) AS tiempo_de_engagement,
geo.continent AS continente,
geo.sub_continent AS sub_continente,
geo.country AS pais,
geo.region AS provincia_o_estado,
geo.city AS ciudad,
SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS parametros WHERE parametros.key = 'page_location') AS STRING) AS url_de_la_pagina,
SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS parametros WHERE parametros.key = 'page_title') AS STRING) AS titulo_de_la_pagina,
SAFE_CAST((SELECT value.string_value FROM UNNEST(event_params) AS parametros WHERE parametros.key = 'page_referrer') AS STRING) AS url_de_la_pagina_referente,

SELECT *
FROM base