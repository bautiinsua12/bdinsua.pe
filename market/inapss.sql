### InApp - Segmento Oferta Convergente Market ###

#Definición de variables
DECLARE v_periodo DATE;
DECLARE v_fecha_inicio DATE;
DECLARE v_fecha_fin DATE;
DECLARE v_fecha_inicio_ga STRING;
DECLARE v_fecha_fin_ga STRING;

#SET v_periodo = "2026-06-01";
SET v_periodo = (SELECT MAX(FechaEntidad) from `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque`);
SET (v_fecha_inicio, v_fecha_fin) = (
  (SELECT DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)),
  (SELECT DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY))
  );

SET v_fecha_inicio_ga = REPLACE(CAST(v_fecha_inicio AS STRING), '-', '');
SET v_fecha_fin_ga = REPLACE(CAST(v_fecha_fin AS STRING), '-', '');
 
INSERT INTO `telecom-bq.SegmentMemberships.SegmentMemberships` (instance_id, identity, segment_labels)

#Clientes que ingresaron a la app en los últimos 30 días
WITH firebase_id AS (
SELECT 
  DISTINCT user_id,
  #parameters.context_account_id.string_value AS LINEA_HASH,
  (SELECT user.value.string_value FROM UNNEST(`user_properties`) user WHERE key ='install_id_firebase') AS install_firebase_id
FROM `teco-prod-datalake-8f6a.analytics_236319532.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
AND (SELECT user.value.string_value FROM UNNEST(`user_properties`) user WHERE key ='install_id_firebase') IS NOT NULL
),

parque_total as (
select
  per.PersonaDocumentoNumero as DNI,
  pa.ProductoTipoNombre
FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque` pa
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta_m` cta 
  ON pa.CuentaFacturacionSK = cta.CuentaSK AND pa.FechaEntidad = cta.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente_m` cte 
  ON cta.ClienteSK = cte.ClienteSK AND cta.FechaEntidad = cte.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona_m` per 
  ON cte.PersonaSK = per.PersonaSK AND cte.FechaEntidad = per.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.DM_Domicilio_Full` dmf 
  ON cta.CuentaDomicilioFacturacionSK = dmf.DomicilioSK
WHERE pa.FechaEntidad = CURRENT_DATE()-1
AND pa.ProductoAdquiridoMarcaParqueActivo IS TRUE
),

nav as(
SELECT DISTINCT
  dni,
  id_parque AS linea
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events` a
INNER JOIN `telecom-bq.TEMP_Digital_e4.web_cookies_repositorio` b
  ON a.user_pseudo_id = b.clientId_cookie
WHERE DATE(event_timestamp, 'America/Argentina/Buenos_Aires') >= '2026-04-01'
  AND hostname = 'tienda.personal.com.ar' or hostname = 'market.personal.com.ar'
  AND ep_page_location NOT LIKE '%/checkout/flow%'
  AND ep_page_location NOT LIKE '%/checkout/portabilidad%'
  AND ep_page_location NOT LIKE '%/flow/checkout%'
  AND ep_page_location NOT LIKE '%/flow/portabilidad%'
  AND ep_page_location NOT LIKE '%webview%'
  AND ep_page_location NOT LIKE '%checkout/plan%'
),

market as (
SELECT 
  nro_documento as dni, 
  nombre, 
  apellido, 
  email
FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
WHERE flag_venta_conciliada IS TRUE
),

parque_movil as (
  SELECT 
    dni
  FROM parque_total
  WHERE UPPER(ProductoTipoNombre) IN ('PLAN HIBRIDO' , 'PLAN POSPAGO')
  GROUP BY ALL
),

parque_internet AS (
  SELECT 
      dni
  FROM parque_total
  WHERE UPPER(ProductoTipoNombre) = "INTERNET"
  GROUP BY ALL
),

base_target AS (
SELECT 
  pm.dni
FROM parque_movil AS pm
INNER JOIN nav na
  ON pm.dni = na.dni
LEFT JOIN market AS mp
  ON pm.dni = mp.dni
INNER JOIN parque_internet AS pi 
  ON pm.dni=pi.dni
WHERE mp.dni IS NULL
)

#Parque total que navegaron por el market y la tienda durante los ultimos 60 dias, que no compraron en la historia del market, que son convergentes y que hayan entrado a la APP en los ultimos 30 dias.

SELECT
  d.install_firebase_id AS instance_id, #install_firabase_id
  TO_HEX(SHA256(CAST(a.dni AS STRING))) AS identity, #id del registro
  'market_convergente_26' AS segment_labels #nombre del segmento
FROM base_target AS a
LEFT JOIN firebase_id d ON TO_HEX(SHA256(CAST(a.dni AS STRING))) = d.user_id
WHERE d.install_firebase_id IS NOT NULL
GROUP BY ALL
;














#Definición de variables
DECLARE v_periodo DATE;
DECLARE v_fecha_inicio DATE;
DECLARE v_fecha_fin DATE;
DECLARE v_fecha_inicio_ga STRING;
DECLARE v_fecha_fin_ga STRING;

SET v_periodo = (SELECT MAX(FechaEntidad) from `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque`);
SET (v_fecha_inicio, v_fecha_fin) = (
  (SELECT DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)),
  (SELECT DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY))
  );

SET v_fecha_inicio_ga = REPLACE(CAST(v_fecha_inicio AS STRING), '-', '');
SET v_fecha_fin_ga = REPLACE(CAST(v_fecha_fin AS STRING), '-', '');

WITH firebase_id AS (
SELECT 
  DISTINCT user_id,
  (SELECT user.value.string_value FROM UNNEST(`user_properties`) user WHERE key ='install_id_firebase') AS install_firebase_id
FROM `teco-prod-datalake-8f6a.analytics_236319532.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
AND (SELECT user.value.string_value FROM UNNEST(`user_properties`) user WHERE key ='install_id_firebase') IS NOT NULL
),

parque_total as (
select
  per.PersonaDocumentoNumero as DNI,
  pa.ProductoTipoNombre
FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque` pa
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta_m` cta 
  ON pa.CuentaFacturacionSK = cta.CuentaSK AND pa.FechaEntidad = cta.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente_m` cte 
  ON cta.ClienteSK = cte.ClienteSK AND cta.FechaEntidad = cte.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona_m` per 
  ON cte.PersonaSK = per.PersonaSK AND cte.FechaEntidad = per.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.DM_Domicilio_Full` dmf 
  ON cta.CuentaDomicilioFacturacionSK = dmf.DomicilioSK
WHERE pa.FechaEntidad = CURRENT_DATE()-1
AND pa.ProductoAdquiridoMarcaParqueActivo IS TRUE
),

nav as(
SELECT DISTINCT
  dni,
  id_parque AS linea
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events` a
INNER JOIN `telecom-bq.TEMP_Digital_e4.web_cookies_repositorio` b
  ON a.user_pseudo_id = b.clientId_cookie
WHERE DATE(event_timestamp, 'America/Argentina/Buenos_Aires') >= '2026-04-01'
  AND hostname IN ( 'tienda.personal.com.ar','www.personal.com.ar/tienda', 'www.personal.com.ar/cart', 'www.personal.com.ar/checkout', 'www.personal.com.ar/hotsale', 'www.personal.com.ar/cybermonday')
  AND hostname != 'market.personal.com.ar'
  AND flg_tienda
  AND dni IS NOT NULL
),

market as (
SELECT 
  nro_documento as dni, 
  nombre, 
  apellido, 
  email
FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
WHERE flag_venta_conciliada IS TRUE
),

parque_movil as (
  SELECT dni
  FROM parque_total
  WHERE UPPER(ProductoTipoNombre) IN ('PLAN HIBRIDO' , 'PLAN POSPAGO')
  GROUP BY ALL
),

parque_internet AS (
  SELECT dni
  FROM parque_total
  WHERE UPPER(ProductoTipoNombre) = "INTERNET"
  GROUP BY ALL
),

base_target AS (
SELECT pm.dni
FROM parque_movil AS pm
INNER JOIN nav na ON pm.dni = na.dni
LEFT JOIN market AS mp ON pm.dni = mp.dni
INNER JOIN parque_internet AS pi ON pm.dni = pi.dni
WHERE mp.dni IS NULL
),

resultado_final AS (
SELECT
  d.install_firebase_id AS instance_id,
  a.dni,
  TO_HEX(SHA256(CAST(a.dni AS STRING))) AS identity,
  'mrkt_convergente_v2' AS segment_labels
FROM base_target AS a
LEFT JOIN firebase_id d ON TO_HEX(SHA256(CAST(a.dni AS STRING))) = d.user_id
WHERE d.install_firebase_id IS NOT NULL
GROUP BY ALL
)

SELECT
  COUNT(DISTINCT instance_id) AS cant_instance_id,
  COUNT(DISTINCT dni) AS cant_dni,
  COUNT(*) AS cant_filas
FROM resultado_final










### InApp - Segmento Oferta Convergente Market ###

#Definición de variables
DECLARE v_periodo DATE;
DECLARE v_fecha_inicio DATE;
DECLARE v_fecha_fin DATE;
DECLARE v_fecha_inicio_ga STRING;
DECLARE v_fecha_fin_ga STRING;

--SET v_periodo = "2026-06-01";
SET v_periodo = (SELECT MAX(FechaEntidad) from `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque`);
SET (v_fecha_inicio, v_fecha_fin) = (
  (SELECT DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)),
  (SELECT DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY))
  );

SET v_fecha_inicio_ga = REPLACE(CAST(v_fecha_inicio AS STRING), '-', '');
SET v_fecha_fin_ga = REPLACE(CAST(v_fecha_fin AS STRING), '-', '');
 
INSERT INTO `telecom-bq.SegmentMemberships.SegmentMemberships` (instance_id, identity, segment_labels)

#Clientes que ingresaron a la app en los últimos 30 días
WITH firebase_id AS (
SELECT 
  DISTINCT user_id,
  #parameters.context_account_id.string_value AS LINEA_HASH,
  (SELECT user.value.string_value FROM UNNEST(`user_properties`) user WHERE key ='install_id_firebase') AS install_firebase_id
FROM `teco-prod-datalake-8f6a.analytics_236319532.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
AND (SELECT user.value.string_value FROM UNNEST(`user_properties`) user WHERE key ='install_id_firebase') IS NOT NULL
),

parque_total as (
select
  per.PersonaDocumentoNumero as DNI,
  pa.ProductoTipoNombre
FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque` pa
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta_m` cta 
  ON pa.CuentaFacturacionSK = cta.CuentaSK AND pa.FechaEntidad = cta.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente_m` cte 
  ON cta.ClienteSK = cte.ClienteSK AND cta.FechaEntidad = cte.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona_m` per 
  ON cte.PersonaSK = per.PersonaSK AND cte.FechaEntidad = per.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.DM_Domicilio_Full` dmf 
  ON cta.CuentaDomicilioFacturacionSK = dmf.DomicilioSK
WHERE pa.FechaEntidad = CURRENT_DATE()-1
AND pa.ProductoAdquiridoMarcaParqueActivo IS TRUE
),

nav as(
SELECT DISTINCT
  dni,
  id_parque AS linea
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events` a
INNER JOIN `telecom-bq.TEMP_Digital_e4.web_cookies_repositorio` b
  ON a.user_pseudo_id = b.clientId_cookie
WHERE DATE(event_timestamp, 'America/Argentina/Buenos_Aires') >= '2026-04-01'
  AND hostname IN ( 'tienda.personal.com.ar','www.personal.com.ar/tienda', 'www.personal.com.ar/cart', 'www.personal.com.ar/checkout', 'www.personal.com.ar/hotsale', 'www.personal.com.ar/cybermonday')
  AND hostname != 'market.personal.com.ar'
  AND flg_tienda
  AND dni IS NOT NULL
),

market as (
SELECT 
  nro_documento as dni, 
  nombre, 
  apellido, 
  email
FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
WHERE flag_venta_conciliada IS TRUE
),

parque_movil as (
  SELECT 
    dni
  FROM parque_total
  WHERE UPPER(ProductoTipoNombre) IN ('PLAN HIBRIDO' , 'PLAN POSPAGO')
  GROUP BY ALL
),

parque_internet AS (
  SELECT 
      dni
  FROM parque_total
  WHERE UPPER(ProductoTipoNombre) = "INTERNET"
  GROUP BY ALL
),

base_target AS (
SELECT 
  pm.dni
FROM parque_movil AS pm
INNER JOIN nav na
  ON pm.dni = na.dni
LEFT JOIN market AS mp
  ON pm.dni = mp.dni
INNER JOIN parque_internet AS pi 
  ON pm.dni=pi.dni
WHERE mp.dni IS NULL
)

SELECT
  d.install_firebase_id AS instance_id, #install_firabase_id
  TO_HEX(SHA256(CAST(a.dni AS STRING))) AS identity, #id del registro
  'market_convergente_26_v2' AS segment_labels #nombre del segmento
FROM base_target AS a
LEFT JOIN firebase_id d ON TO_HEX(SHA256(CAST(a.dni AS STRING))) = d.user_id
WHERE d.install_firebase_id IS NOT NULL
GROUP BY ALL
;