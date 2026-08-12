WITH
  -- Sesiones con personalización
personalizaciones AS (
SELECT
PARSE_DATE("%Y%m%d", event_date) AS Fecha,
user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS Session_ID,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250616` 
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
AND event_name = 'impression'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') LIKE '%se actualizaron los precios para el dni%'
GROUP BY Fecha, Session_ID
),

-- Sesiones con búsqueda (y término)
busquedas AS (
SELECT
PARSE_DATE("%Y%m%d", event_date) AS Fecha,
user_pseudo_id||(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS Session_ID,
ANY_VALUE( (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'search_term')) AS termino_buscado
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250616`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
AND event_name = 'view_search_results'
GROUP BY Fecha, Session_ID
),

-- Sesiones con compra
compras AS (
SELECT DISTINCT 
PARSE_DATE("%Y%m%d", event_date) AS Fecha,
user_pseudo_id||(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS Session_ID
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250616`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
AND event_name = 'purchase'
AND ecommerce.transaction_id IS NOT NULL
AND ecommerce.transaction_id <> '(not set)'
  ),

-- Sesiones (cualquiera que personalize, busque o compre)
todas_sesiones AS (
SELECT Fecha, Session_ID FROM personalizaciones
UNION DISTINCT
SELECT Fecha, Session_ID FROM busquedas
UNION DISTINCT
SELECT Fecha, Session_ID FROM compras
)

SELECT
ts.Fecha,
ts.Session_ID,
-- flag de personalización
IF(p.Session_ID IS NOT NULL, TRUE, FALSE) AS personalizacion,
-- si buscó, muestro el término; si no, FALSE
IF( b.Session_ID IS NOT NULL, b.termino_buscado,'false') AS buscador,
-- flag de compra
IF(c.Session_ID IS NOT NULL, TRUE, FALSE) AS compro

FROM todas_sesiones ts
LEFT JOIN personalizaciones p
ON ts.Fecha = p.Fecha
AND ts.Session_ID = p.Session_ID

LEFT JOIN busquedas b
ON ts.Fecha = b.Fecha
AND ts.Session_ID = b.Session_ID

LEFT JOIN compras c
ON ts.Fecha = c.Fecha
AND ts.Session_ID = c.Session_ID

ORDER BY ts.Fecha, ts.Session_ID;
