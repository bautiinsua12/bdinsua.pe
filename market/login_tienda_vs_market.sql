DECLARE v_fecha_inicio STRING DEFAULT '20260301'; 
DECLARE v_fecha_fin STRING DEFAULT '20260329';

WITH sesiones AS (
SELECT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  MAX((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension')) AS user_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'session_start'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY session_id
)

SELECT
  'Sesiones con Login' AS tipo_sesion,
  COUNT(DISTINCT CASE WHEN user_id IS NOT NULL THEN session_id END) AS sesiones,
  ROUND(SAFE_DIVIDE(COUNT(DISTINCT CASE WHEN user_id IS NOT NULL THEN session_id END),COUNT(DISTINCT session_id)) * 100, 2) AS pct
FROM sesiones

UNION ALL

SELECT
  'Sesiones sin Login' AS tipo_sesion,
  COUNT(DISTINCT CASE WHEN user_id IS NULL THEN session_id END) AS sesiones,
  ROUND(SAFE_DIVIDE(COUNT(DISTINCT CASE WHEN user_id IS NULL THEN session_id END),COUNT(DISTINCT session_id)) * 100, 2) AS pct
FROM sesiones

UNION ALL

SELECT
  'Total' AS tipo_sesion,
  COUNT(DISTINCT session_id) AS sesiones,
  100.00 AS pct
FROM sesiones










DECLARE v_fecha_inicio STRING DEFAULT '20260301'; 
DECLARE v_fecha_fin STRING DEFAULT '20260329';

WITH eventos AS (
SELECT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  event_name,
  (SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension') AS user_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name IN ('session_start', 'begin_checkout', 'purchase')
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
),

sesiones AS (
SELECT
  session_id,
  MAX(CASE WHEN event_name = 'session_start' AND user_id IS NOT NULL THEN 1 END) AS tuvo_login,
  MAX(CASE WHEN event_name = 'begin_checkout' THEN 1 END) AS tuvo_checkout,
  MAX(CASE WHEN event_name = 'purchase' THEN 1 END) AS tuvo_purchase
FROM eventos
GROUP BY session_id
),

conteos AS (
SELECT
  COUNT(DISTINCT session_id) AS total_sesiones,
  COUNT(DISTINCT CASE WHEN tuvo_login = 1 THEN session_id END) AS sesiones_logueadas,
  COUNT(DISTINCT CASE WHEN tuvo_login = 1 AND tuvo_checkout = 1 THEN session_id END) AS logueadas_con_checkout,
  COUNT(DISTINCT CASE WHEN tuvo_login = 1 AND tuvo_checkout = 1 AND tuvo_purchase = 1 THEN session_id END)  AS logueadas_con_purchase
  FROM sesiones
)

SELECT tipo_sesion, sesiones, ROUND(SAFE_DIVIDE(sesiones, total_sesiones) * 100, 2) AS pct_sobre_total
FROM conteos,
UNNEST([
  STRUCT('Total sesiones' AS tipo_sesion, total_sesiones AS sesiones),
  STRUCT('Sesiones logueadas' AS tipo_sesion, sesiones_logueadas AS sesiones),
  STRUCT('Logueadas que iniciaron checkout' AS tipo_sesion, logueadas_con_checkout AS sesiones),
  STRUCT('Logueadas que completaron compra' AS tipo_sesion, logueadas_con_purchase AS sesiones)
])








------------------------------------------

-----------------------------------------




DECLARE v_fecha_inicio STRING DEFAULT '20260301'; 
DECLARE v_fecha_fin STRING DEFAULT '20260329';

WITH sesiones AS (
SELECT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  MAX((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension')) AS user_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'session_start'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY session_id
),

checkout AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'begin_checkout'
),

envio AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'add_shipping_info'
),

pago AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'add_payment_info'
),

purchase AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
),

base AS (
SELECT 
  CASE 
  WHEN s.user_id IS NOT NULL THEN 'Sesiones con login'
  ELSE 'Sesiones sin login'
  END AS tipo_sesion,
  COUNT(DISTINCT s.session_id) AS sesiones,
  COUNT(DISTINCT c.session_id) AS sesiones_checkout,
  COUNT(DISTINCT e.session_id) AS sesiones_envio,
  COUNT(DISTINCT pa.session_id) AS sesiones_pago,
  COUNT(DISTINCT p.session_id) AS sesiones_compra
FROM sesiones s
LEFT JOIN checkout c ON s.session_id = c.session_id
LEFT JOIN envio e ON s.session_id = e.session_id
LEFT JOIN pago pa ON s.session_id = pa.session_id
LEFT JOIN purchase p ON s.session_id = p.session_id
GROUP BY tipo_sesion
)

SELECT
  tipo_sesion,
  sesiones,
  ROUND(SAFE_DIVIDE(sesiones, SUM(sesiones) OVER()) * 100, 2) AS pct_sesiones_total,
  sesiones_checkout,
  ROUND(SAFE_DIVIDE(sesiones_checkout, sesiones) * 100,2) AS pct_checkout,
  sesiones_envio,
  ROUND(SAFE_DIVIDE(sesiones_envio, sesiones_checkout) * 100,2) AS pct_envio,
  sesiones_pago,
  ROUND(SAFE_DIVIDE(sesiones_pago, sesiones_envio) * 100,2) AS pct_pago,
  sesiones_compra,
  ROUND(SAFE_DIVIDE(sesiones_compra, sesiones_pago)* 100,2) AS pct_compra

FROM base
ORDER BY sesiones DESC;








-------------------------------------------
--------------------------------------------
-------------------------------------------


DECLARE v_fecha_inicio STRING DEFAULT '20260301'; 
DECLARE v_fecha_fin STRING DEFAULT '20260329';

WITH sesiones AS (
SELECT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  MAX((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension')) AS user_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'page_view'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY session_id
),

checkout AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'begin_checkout'
),

envio AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'add_shipping_info'
),

pago AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'add_payment_info'
),

purchase AS (
SELECT DISTINCT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
),

base AS (
SELECT  
  CASE 
    WHEN s.user_id IS NOT NULL THEN 'Logueado'
    ELSE 'No Logueado'
  END AS tipo_sesion,
  COUNT(DISTINCT s.session_id) AS sesiones,
  COUNT(DISTINCT c.session_id) AS sesiones_checkout,
  COUNT(DISTINCT e.session_id) AS sesiones_envio,
  COUNT(DISTINCT pa.session_id) AS sesiones_pago,
  COUNT(DISTINCT p.session_id) AS sesiones_compra
FROM sesiones s
LEFT JOIN checkout c ON s.session_id = c.session_id
LEFT JOIN envio e ON s.session_id = e.session_id
LEFT JOIN pago pa ON s.session_id = pa.session_id
LEFT JOIN purchase p ON s.session_id = p.session_id
GROUP BY tipo_sesion
)

SELECT
  tipo_sesion,
  sesiones,
  ROUND(SAFE_DIVIDE(sesiones, SUM(sesiones) OVER()) * 100, 2) AS pct_sesiones_total,
  sesiones_checkout,
  ROUND(SAFE_DIVIDE(sesiones_checkout, sesiones) * 100,2) AS pct_checkout,
  sesiones_envio,
  ROUND(SAFE_DIVIDE(sesiones_envio, sesiones_checkout) * 100,2) AS pct_envio,
  sesiones_pago,
  ROUND(SAFE_DIVIDE(sesiones_pago, sesiones_envio) * 100,2) AS pct_pago,
  sesiones_compra,
  ROUND(SAFE_DIVIDE(sesiones_compra, sesiones_pago)* 100,2) AS pct_compra
FROM base
ORDER BY sesiones DESC;










DECLARE v_fecha_inicio STRING DEFAULT '20260330'; 
DECLARE v_fecha_fin STRING DEFAULT '20260330';

WITH eventos AS (
SELECT
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  event_timestamp,
  event_name,
  (SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension') AS user_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
),

-- Primer momento de login por sesión
login AS (
SELECT
  session_id,
  MIN(event_timestamp) AS ts_login
FROM eventos
WHERE user_id IS NOT NULL
GROUP BY session_id
),

-- Primer view_item por sesión
view_item AS (
SELECT
  session_id,
  MIN(event_timestamp) AS ts_view_item
FROM eventos
WHERE event_name = 'view_item'
GROUP BY session_id
),

checkout AS (
SELECT DISTINCT session_id
FROM eventos
WHERE event_name = 'begin_checkout'
),

envio AS (
SELECT DISTINCT session_id
FROM eventos
WHERE event_name = 'add_shipping_info'
),

pago AS (
SELECT DISTINCT session_id
FROM eventos
WHERE event_name = 'add_payment_info'
),

purchase AS (
SELECT DISTINCT session_id
FROM eventos
WHERE event_name = 'purchase'
),

-- Clasificación de sesiones
sesiones_clasificadas AS (
SELECT
  e.session_id,
  CASE 
    WHEN l.session_id IS NULL THEN 'No Logueado'
    WHEN a.ts_view_item IS NULL THEN 'Logueado (sin ATC)'
    WHEN l.ts_login <= a.ts_view_item THEN 'Login antes view item'
    WHEN l.ts_login > a.ts_view_item THEN 'Login despues view item'
  END AS tipo_sesion
FROM (SELECT DISTINCT session_id FROM eventos) e
LEFT JOIN login l ON e.session_id = l.session_id
LEFT JOIN view_item a ON e.session_id = a.session_id
),

base AS (
SELECT  
  s.tipo_sesion,
  COUNT(DISTINCT s.session_id) AS sesiones,
  COUNT(DISTINCT c.session_id) AS sesiones_checkout,
  COUNT(DISTINCT e.session_id) AS sesiones_envio,
  COUNT(DISTINCT pa.session_id) AS sesiones_pago,
  COUNT(DISTINCT p.session_id) AS sesiones_compra
FROM sesiones_clasificadas s
LEFT JOIN checkout c ON s.session_id = c.session_id
LEFT JOIN envio e ON s.session_id = e.session_id
LEFT JOIN pago pa ON s.session_id = pa.session_id
LEFT JOIN purchase p ON s.session_id = p.session_id
GROUP BY tipo_sesion
)

SELECT
  tipo_sesion,
  sesiones,
  ROUND(SAFE_DIVIDE(sesiones, SUM(sesiones) OVER()) * 100, 2) AS pct_sesiones_total,
  sesiones_checkout,
  ROUND(SAFE_DIVIDE(sesiones_checkout, sesiones) * 100,2) AS pct_checkout,
  sesiones_envio,
  ROUND(SAFE_DIVIDE(sesiones_envio, sesiones_checkout) * 100,2) AS pct_envio,
  sesiones_pago,
  ROUND(SAFE_DIVIDE(sesiones_pago, sesiones_envio) * 100,2) AS pct_pago,
  sesiones_compra,
  ROUND(SAFE_DIVIDE(sesiones_compra, sesiones_pago)* 100,2) AS pct_compra
FROM base
ORDER BY sesiones DESC;