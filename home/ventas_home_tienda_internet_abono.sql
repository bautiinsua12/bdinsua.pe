DECLARE v_fecha_inicio STRING DEFAULT '20251217'; 
DECLARE v_fecha_fin STRING DEFAULT '20260220';


WITH derivacion_home AS (
SELECT 
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component,
  COUNT(*) AS clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'ui_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') IN ('menu header', 'header principal')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'ecosystem') = 'personal :: home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') IN ('tienda','celulares','smart tv','computacion','audio','electrodomesticos','smartwatch','hogar','lanzamientos','productos sustentables','smarthome','inicio')
GROUP BY user_pseudo_id, session_id, element, component
),

ventas_tienda AS (
SELECT DISTINCT
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  ecommerce.transaction_id AS transaction_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND event_name = 'purchase'
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND ecommerce.transaction_id IS NOT NULL
  AND ecommerce.transaction_id <> '(not set)'
)

SELECT
  d.element,
  d.component,
  d.user_pseudo_id AS usuarios,
  d.session_id AS sesiones,
  d.clicks, 
  v.transaction_id
FROM derivacion_home d
LEFT JOIN ventas_tienda v
  ON d.user_pseudo_id = v.user_pseudo_id
 AND d.session_id = v.session_id
GROUP BY d.user_pseudo_id,d.session_id, d.element, d.component, d.clicks, v.transaction_id






--CLICKS EN HEADER ABONO PORTA

DECLARE v_fecha_inicio STRING DEFAULT '20260106'; 
DECLARE v_fecha_fin STRING DEFAULT '20260106';


SELECT 
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component,
  COUNT(DISTINCT user_pseudo_id) as usuarios,
  COUNT(DISTINCT CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sesiones,
  COUNT(*) AS clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'ui_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') IN ('menu header', 'header principal')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'ecosystem') = 'personal :: home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') IN ('movil','portabilidad','nueva linea abono')



--Clicks en productos ABONO PORTA

DECLARE v_fecha_inicio STRING DEFAULT '20260106'; 
DECLARE v_fecha_fin STRING DEFAULT '20260106';


SELECT
  COUNT(DISTINCT user_pseudo_id) AS usuarios,
  COUNT(DISTINCT CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sesiones,
  COUNT(*) AS clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'select_item'
  AND items.item_category LIKE 'suscripciones'
  AND (items.item_category2 LIKE 'combo' OR (items.item_category2 LIKE 'movil' AND items.item_list_name LIKE '/portabilidad :: cards de ofertas'))





-- CRUCE HEADER ABONO PORTA CON CLICKS EN PRODUCTOS 

DECLARE v_fecha_inicio STRING DEFAULT '20251217'; 
DECLARE v_fecha_fin STRING DEFAULT '20260220';

WITH header AS (

SELECT 
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  COUNT(*) AS header_clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'ui_interaction'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') IN ('menu header', 'header principal')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'ecosystem') = 'personal :: home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'home'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') IN ('movil','portabilidad','nueva linea abono')

GROUP BY user_pseudo_id, session_id
),

productos AS (

SELECT
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  COUNT(*) AS producto_clicks
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items

WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'www.personal.com.ar'
  AND event_name = 'select_item'
  AND items.item_category LIKE 'suscripciones'
  AND (items.item_category2 LIKE 'combo' OR (items.item_category2 LIKE 'movil'AND items.item_list_name LIKE '/portabilidad :: cards de ofertas'))
GROUP BY user_pseudo_id, session_id
)


SELECT
  -- Header totals
  COUNT(DISTINCT h.user_pseudo_id) AS usuarios_header,
  COUNT(DISTINCT h.session_id) AS sesiones_header,
  SUM(h.header_clicks) AS clicks_header,
  -- De esos, los que tocaron producto
  COUNT(DISTINCT CASE WHEN p.session_id IS NOT NULL THEN h.user_pseudo_id END) AS usuarios_que_tocaron_producto,
  COUNT(DISTINCT CASE WHEN p.session_id IS NOT NULL THEN h.session_id END) AS sesiones_que_tocaron_producto,
  SUM(p.producto_clicks) AS clicks_producto
FROM header h
LEFT JOIN productos p
  ON h.user_pseudo_id = p.user_pseudo_id
 AND h.session_id = p.session_id;