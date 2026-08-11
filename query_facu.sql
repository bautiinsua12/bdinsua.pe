# Definición de variables
DECLARE v_fecha_inicio, v_fecha_fin DATE;
DECLARE v_fecha_inicio_ga, v_fecha_fin_ga STRING;
DECLARE v_fecha_control NUMERIC;

SET v_fecha_inicio = DATE_ADD((SELECT MAX(fecha) FROM `telecom-bq.TEMP_Ivanna_e4.20250212_fwd_flowfull_contrataciondigital_diario`), INTERVAL 1 DAY);
SET v_fecha_fin = CURRENT_DATE();

SET v_fecha_inicio_ga = REPLACE(CAST(v_fecha_inicio AS STRING), '-', '');
SET v_fecha_fin_ga = REPLACE(CAST(v_fecha_fin AS STRING), '-', '');

INSERT INTO `telecom-bq.TEMP_Ivanna_e4.20250212_fwd_flowfull_contrataciondigital_diario`

WITH ga_total_events AS (

-- Fuente principal: events_*
WITH events_data AS (
 SELECT
 event_timestamp,
 event_name,
 event_date,
 user_pseudo_id,
 event_params,
 items,
 device,
 geo,
 ecommerce,
 collected_traffic_source,
 session_traffic_source_last_click
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga AND v_fecha_fin_ga
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')
  LIKE ANY ("%/flow-full%", "%flow.com.ar/form%", "%checkout/flow%")
  AND device.web_info.hostname LIKE ANY ("%tienda.personal.com.ar%", "%flow.com.ar%")
  ),

  -- Fuente secundaria: intraday → solo si falta el día final
intraday_data AS (
  SELECT
  event_timestamp,
  event_name,
  event_date,
  user_pseudo_id,
  event_params,
  items,
  device,
  geo,
  ecommerce,
  collected_traffic_source,
  session_traffic_source_last_click
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_intraday_*`
WHERE _TABLE_SUFFIX = v_fecha_fin_ga
  AND NOT EXISTS ( SELECT 1 FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*` WHERE _TABLE_SUFFIX = v_fecha_fin_ga)
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE ANY ("%/flow-full%", "%flow.com.ar/form%", "%checkout/flow%")
  AND device.web_info.hostname LIKE ANY ("%tienda.personal.com.ar%", "%flow.com.ar%")
)

SELECT * FROM events_data
  UNION ALL
SELECT * FROM intraday_data

),

ga_experiment AS (
SELECT 
  PARSE_DATE('%Y%m%d', event_date) AS fecha,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'feature') AS experiment,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'variant') AS variant,
  user_pseudo_id AS client_id,
  CONCAT(user_pseudo_id, "_",
  (SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS session_id
FROM ga_total_events
WHERE event_name = "experiment"
),

ga_flowfull_pv AS (
SELECT 
  PARSE_DATE('%Y%m%d', event_date) AS fecha,
  CONCAT(user_pseudo_id, "_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS session_id,
  user_pseudo_id,
  device.category AS device_category,
  CONCAT(session_traffic_source_last_click.cross_channel_campaign.source,' / ', session_traffic_source_last_click.cross_channel_campaign.medium) AS source_medium,
CASE 
  WHEN (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'entrances') = 1 THEN "como primera url de la sesión"
  WHEN (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') LIKE "%/tv-cable%" THEN "desde card de TV Cable"
  WHEN (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%icn=flow_full&ici=quicklinks_flow%" THEN "desde accesos directos en Home Flow"
  ELSE "desde otro componente / landing"
  END AS previous_step,
  ROW_NUMBER() OVER (PARTITION BY CONCAT(user_pseudo_id, "_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id'))
  ORDER BY event_timestamp ASC) AS row_n
FROM ga_total_events
WHERE event_name = "page_view"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%/flow-full%"
),

ga_flowfull_session_ref AS (
SELECT 
  pv.*, 
  ex.experiment, 
  ex.variant
FROM ga_flowfull_pv pv
LEFT JOIN ga_experiment ex ON pv.session_id = ex.session_id
  WHERE pv.row_n = 1
),

ga_flow_full_addtocart AS (
SELECT
  CONCAT(user_pseudo_id, "_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS addtocat_session_id
FROM ga_total_events
WHERE event_name = "add_to_cart"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%/flow-full%"
GROUP BY ALL
),

ga_flow_full_modal_error AS (
SELECT
  CONCAT(user_pseudo_id, "_",
  (SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS modal_error_session_id
FROM ga_total_events
WHERE event_name = "error_web"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%/flow-full%"
GROUP BY ALL
),

ga_flow_full_modal_continuar AS (
SELECT
  CONCAT(user_pseudo_id, "_",
  (SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS modal_continuar_session_id
FROM ga_total_events
WHERE event_name = "ui_interaction"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') LIKE "%modal%"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') LIKE "%continuar%"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%/flow-full%"
),

ga_flow_full_modal_respuesta AS (
SELECT
  CONCAT(user_pseudo_id, "_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS modal_respuesta_session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS modal_respuesta_crm,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'dni') AS modal_respuesta_dni
FROM ga_total_events
WHERE event_name = "backend_service"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%/flow-full%"
),

ga_flow_form_pv AS (
SELECT 
  CONCAT(user_pseudo_id, "_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS flow_form_pv_session_id,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'),R'[?&]idOferta=([^&]+)') AS flow_form_pv_id_oferta
FROM ga_total_events
WHERE event_name = "page_view"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')
  LIKE "%flow.com.ar/form%"
GROUP BY ALL
),

ga_flow_form_purchase AS (
SELECT 
  CONCAT(user_pseudo_id, "_", (SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS flow_form_purchase_session_id,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), R'[?&]idOferta=([^&]+)') AS flow_form_purchase_id_oferta
FROM ga_total_events
WHERE event_name = "purchase"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%flow.com.ar/form%"
GROUP BY ALL
),

ga_cho_step_1 AS (
SELECT
  CONCAT(user_pseudo_id, "_",
  (SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_step_1_session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'dni') AS cho_step_1_dni,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS cho_step_1_crm
FROM ga_total_events
WHERE event_name IN ("begin_checkout", "checkout_step")
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'operation_step') = 1
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%checkout/flow%"
GROUP BY ALL
),

ga_cho_step_2 AS (
SELECT
  CONCAT(user_pseudo_id, "_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_step_2_session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'dni') AS cho_step_2_dni
FROM ga_total_events
WHERE event_name IN ("begin_checkout", "checkout_step")
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'operation_step') = 2
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%checkout/flow%"
GROUP BY ALL
),

ga_cho_step_3 AS (
SELECT
  CONCAT(user_pseudo_id, "_", (SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_step_3_session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'dni') AS cho_step_3_dni
FROM ga_total_events
WHERE event_name IN ("begin_checkout", "checkout_step")
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'operation_step') = 3
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%checkout/flow%"
GROUP BY ALL
),

ga_cho_purchase AS (
SELECT
  CONCAT(user_pseudo_id, "_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_purchase_session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'dni') AS cho_purchase_dni,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'transaction_id') AS cho_purchase_id
FROM ga_total_events
WHERE event_name LIKE "purchase"
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE "%checkout/flow%"
  GROUP BY ALL
),

sf_ordenes AS (
SELECT
  DATE(fto.OrdenFechaCreacionSRC, 'America/Argentina/Buenos_Aires') AS sf_fecha,
  fto.OrdenSRCId AS sf_orden_id,
  fto.TecoOrdenExternalId AS sf_teco_order,
  fto.OrdenCanalOrigenNombre AS sf_canalidad,
  TO_HEX(SHA256(SAFE_CAST(per.PersonaDocumentoNumero AS STRING))) AS sf_dni_hasheado,
  fto.OrdenEstadoTrackeoNombre AS sf_orden_estado
FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_orden` fto
INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_orden_item` ftoi 
  ON fto.OrdenSK = ftoi.OrdenSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_producto` pr 
  ON ftoi.ProductoSK = pr.ProductoSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta` cn 
  ON fto.CuentaSK = cn.CuentaSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente` cli 
  ON cn.ClienteSK = cli.ClienteSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona` per 
  ON cli.PersonaSK = per.PersonaSK
WHERE DATE(fto.OrdenFechaCreacionSRC, 'America/Argentina/Buenos_Aires') BETWEEN v_fecha_inicio AND v_fecha_fin
  AND fto.OrdenCanalOrigenNombre = 'E-COMMERCE'
  AND UPPER(pr.ProductoNombre) LIKE '%FLOW FULL SIN DECO%'
  AND fto.TecoOrdenExternalId IS NOT NULL
GROUP BY ALL
)

SELECT 
IF(ffs.fecha IS NULL, sfo.sf_fecha, ffs.fecha) AS partitionDate,
  *
FROM ga_flowfull_session_ref AS ffs
LEFT JOIN ga_flow_full_addtocart AS ffatc 
  ON ffs.session_id = ffatc.addtocat_session_id
LEFT JOIN ga_flow_full_modal_error AS ffme 
  ON ffs.session_id = ffme.modal_error_session_id
LEFT JOIN ga_flow_full_modal_continuar AS ffmc 
  ON ffs.session_id = ffmc.modal_continuar_session_id
LEFT JOIN ga_flow_full_modal_respuesta AS ffmr 
  ON ffs.session_id = ffmr.modal_respuesta_session_id
LEFT JOIN ga_flow_form_pv AS fpv 
  ON ffs.session_id = fpv.flow_form_pv_session_id
LEFT JOIN ga_flow_form_purchase AS fpp 
  ON fpv.flow_form_pv_session_id = fpp.flow_form_purchase_session_id
     AND fpv.flow_form_pv_id_oferta = fpp.flow_form_purchase_id_oferta
LEFT JOIN ga_cho_step_1 AS chos1 
  ON ffmr.modal_respuesta_dni = chos1.cho_step_1_dni
     AND ffmr.modal_respuesta_crm = chos1.cho_step_1_crm
LEFT JOIN ga_cho_step_2 AS chos2 
  ON chos1.cho_step_1_session_id = chos2.cho_step_2_session_id
     AND chos1.cho_step_1_dni = chos2.cho_step_2_dni
LEFT JOIN ga_cho_step_3 AS chos3 
  ON chos1.cho_step_1_session_id = chos3.cho_step_3_session_id
     AND chos1.cho_step_1_dni = chos3.cho_step_3_dni
LEFT JOIN ga_cho_purchase AS chop 
  ON chos1.cho_step_1_session_id = chop.cho_purchase_session_id
     AND chos1.cho_step_1_dni = chop.cho_purchase_dni
FULL JOIN sf_ordenes AS sfo 
  ON chos1.cho_step_1_dni = sfo.sf_dni_hasheado
GROUP BY ALL;

-----original

# FWD | Flow Full | Contratacion Digital | Diario #

# Definición de variables
DECLARE v_fecha_inicio,v_fecha_fin DATE;
DECLARE v_fecha_inicio_ga, v_fecha_fin_ga STRING;
DECLARE v_fecha_control numeric;

SET v_fecha_inicio =  DATE_ADD((SELECT MAX(fecha) from `telecom-bq.TEMP_Ivanna_e4.20250212_fwd_flowfull_contrataciondigital_diario`),INTERVAL 1 DAY);
SET v_fecha_fin = CURRENT_DATE();

SET v_fecha_inicio_ga = REPLACE(CAST(v_fecha_inicio AS STRING), '-', '');
SET v_fecha_fin_ga = REPLACE(CAST(v_fecha_fin AS STRING), '-', '');

INSERT INTO `telecom-bq.TEMP_Ivanna_e4.20250212_fwd_flowfull_contrataciondigital_diario`

#Total de eventos
with ga_total_events as (
SELECT
    *
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*` #real time
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio_ga and v_fecha_fin_ga
AND (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ("%/flow-full%","%flow.com.ar/form%", "%checkout/flow%")
AND device.web_info.hostname LIKE ANY ("%tienda.personal.com.ar%","%flow.com.ar%")
),

#Detalle de experimento
ga_experiment as (
    SELECT 
    PARSE_DATE('%Y%m%d', event_date) as fecha,
    event_name,
    ( SELECT value.string_value FROM UNNEST (event_params) WHERE KEY = 'feature') as experiment,
    ( SELECT value.string_value FROM UNNEST (event_params) WHERE KEY = 'variant') as variant,
    user_pseudo_id as client_id,
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS session_id,
  FROM ga_total_events
  WHERE event_name = "experiment"
),

#Pageview de Flow Full
ga_flowfull_pv as (
  select 
      PARSE_DATE('%Y%m%d', event_date) as fecha,
      CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS session_id,
      user_pseudo_id,
      device.category as device_category,
      CONCAT(session_traffic_source_last_click.cross_channel_campaign.source,' / ',session_traffic_source_last_click.cross_channel_campaign.medium) as source_medium,
      case 
        when (SELECT value.int_value from unnest(event_params) where key = 'entrances') = 1 then "como primera url de la sesión"
        when (SELECT value.string_value from unnest(event_params) where key = 'page_referrer') LIKE "%/tv-cable%" then "desde card de TV Cable" 
        when (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE  "%icn=flow_full&ici=quicklinks_flow%" then "desde accesos directos en Home Flow"
        else "desde otro componente / landing"
      end as previous_step,
      ROW_NUMBER() OVER (PARTITION BY CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id'))  ORDER BY event_timestamp ASC) AS row_n
from ga_total_events
  where (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ("%/flow-full%")
  and event_name = "page_view"
),

ga_flowfull_session_ref as (
  select 
    pv.*,
    ex.experiment,
    ex.variant
  from ga_flowfull_pv pv
  left join ga_experiment ex on pv.session_id=ex.session_id
  where pv.row_n = 1
),

ga_flow_full_addtocart as (
  select
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS addtocat_session_id,
  from ga_total_events
  where (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ("%/flow-full%")
  and event_name = "add_to_cart"
  group by all
),

ga_flow_full_modal_error as (
  select
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS modal_error_session_id,
  from ga_total_events
  where (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ("%/flow-full%")
  and event_name = "error_web"
  group by all
),

ga_flow_full_modal_continuar as (
  select
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS modal_continuar_session_id,
  from ga_total_events
  WHERE (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ("%/flow-full%")
  AND event_name = "ui_interaction"
  AND (SELECT value.string_value from unnest(event_params) where key = 'component') like "%modal%"
  AND (SELECT value.string_value from unnest(event_params) where key = 'element') like "%continuar%"
),

ga_flow_full_modal_respuesta as (
  select
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS modal_respuesta_session_id,
    (SELECT value.string_value from unnest(event_params) where key = 'crm')  as modal_respuesta_crm,
    (SELECT value.string_value from unnest(event_params) where key = 'dni') as modal_respuesta_dni,
  from ga_total_events
  WHERE (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ("%/flow-full%")
  AND event_name = "backend_service"
),

ga_flow_form_pv as (
  SELECT 
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS flow_form_pv_session_id,
    REGEXP_EXTRACT((SELECT value.string_value from unnest(event_params) where key = 'page_location'),R'[?&]idOferta=([^&]+)') as flow_form_pv_id_oferta,
  FROM ga_total_events
  WHERE  event_name = "page_view"
  AND (SELECT value.string_value from unnest(event_params) where key = 'page_location') like "%flow.com.ar/form%"
  GROUP BY ALL
),

ga_flow_form_purchase as (
  SELECT 
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS flow_form_purchase_session_id,
    REGEXP_EXTRACT((SELECT value.string_value from unnest(event_params) where key = 'page_location'),R'[?&]idOferta=([^&]+)') as flow_form_purchase_id_oferta,
  FROM ga_total_events
  WHERE event_name = "purchase"
  AND (SELECT value.string_value from unnest(event_params) where key = 'page_location') like "%flow.com.ar/form%"
  GROUP BY ALL
),

ga_cho_step_1 as (
  select
      CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_step_1_session_id,
      (SELECT value.string_value from unnest(event_params) where key = 'dni') as cho_step_1_dni,
       (SELECT value.string_value from unnest(event_params) where key = 'crm')  as cho_step_1_crm,
  from ga_total_events
  where (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ( "%checkout/flow%")
  and event_name in ("begin_checkout","checkout_step")
  and (SELECT value.int_value from unnest(event_params) where key = 'operation_step') = 1
  group by all
),

ga_cho_step_2 as (
  select
      CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_step_2_session_id,
      (SELECT value.string_value from unnest(event_params) where key = 'dni') as cho_step_2_dni,
  from ga_total_events
  where (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ( "%checkout/flow%")
  and event_name in ("begin_checkout","checkout_step")
  and (SELECT value.int_value from unnest(event_params) where key = 'operation_step') = 2
  group by all
),

ga_cho_step_3 as (
  select
      CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_step_3_session_id,
      (SELECT value.string_value from unnest(event_params) where key = 'dni') as cho_step_3_dni,
  from ga_total_events
  where (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ( "%checkout/flow%")
  and event_name in ("begin_checkout","checkout_step")
  and (SELECT value.int_value from unnest(event_params) where key = 'operation_step') = 3
  group by all
),

ga_cho_purchase as (
  select
    CONCAT(user_pseudo_id,"_",(SELECT param.value.int_value FROM UNNEST(event_params) param WHERE param.key = 'ga_session_id')) AS cho_purchase_session_id,
    (SELECT value.string_value from unnest(event_params) where key = 'dni') as cho_purchase_dni,
    (SELECT value.string_value from unnest(event_params) where key = 'transaction_id') as cho_purchase_id,
from ga_total_events
where (SELECT value.string_value from unnest(event_params) where key = 'page_location') LIKE ANY ( "%checkout/flow%")
and event_name LIKE "purchase"
group by all
),

sf_ordenes as (
    SELECT
    DATE(fto.OrdenFechaCreacionSRC , 'America/Argentina/Buenos_Aires') as sf_fecha,
    fto.OrdenSRCId as sf_orden_id,
    fto.TecoOrdenExternalId  AS sf_teco_order,
    fto.OrdenCanalOrigenNombre AS sf_canalidad,
    TO_HEX(SHA256(SAFE_CAST(per.PersonaDocumentoNumero AS STRING))) AS sf_dni_hasheado,
    fto.OrdenEstadoTrackeoNombre as sf_orden_estado,
  FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_orden` fto
  INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_orden_item` ftoi ON fto.OrdenSK = ftoi.OrdenSK
  LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_producto` pr ON ftoi.ProductoSK = pr.ProductoSK
  LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta` cn ON fto.CuentaSK = cn.CuentaSK
  LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente` cli ON cn.ClienteSK = cli.ClienteSK
  LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona` per ON cli.PersonaSK = per.PersonaSK
  LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.DM_Domicilio_Full` dom4 ON cn.CuentaDomicilioFacturacionSK = dom4.DomicilioSK
  WHERE DATE(fto.OrdenFechaCreacionSRC , 'America/Argentina/Buenos_Aires') BETWEEN v_fecha_inicio and v_fecha_fin
  AND (fto.OrdenCanalOrigenNombre = 'E-COMMERCE')
  AND UPPER(pr.ProductoNombre) LIKE '%FLOW FULL SIN DECO%'
  AND fto.TecoOrdenExternalId IS NOT NULL
  GROUP BY ALL
)

select 
  if(ffs.fecha is null,sfo.sf_fecha,ffs.fecha) as partitionDate,
  *
from ga_flowfull_session_ref as ffs
left join ga_flow_full_addtocart as ffatc on ffs.session_id=ffatc.addtocat_session_id
left join ga_flow_full_modal_error as ffme on ffs.session_id=ffme.modal_error_session_id
left join ga_flow_full_modal_continuar as ffmc on ffs.session_id=ffmc.modal_continuar_session_id
left join ga_flow_full_modal_respuesta as ffmr on ffs.session_id=ffmr.modal_respuesta_session_id
left join ga_flow_form_pv as fpv on ffs.session_id=fpv.flow_form_pv_session_id
left join ga_flow_form_purchase as fpp on (fpv.flow_form_pv_session_id = fpp.flow_form_purchase_session_id and fpv.flow_form_pv_id_oferta=fpp.flow_form_purchase_id_oferta)
left join ga_cho_step_1 as chos1 on (ffmr.modal_respuesta_dni=chos1.cho_step_1_dni and ffmr.modal_respuesta_crm=chos1.cho_step_1_crm)
left join ga_cho_step_2 as chos2 on (chos1.cho_step_1_session_id=chos2.cho_step_2_session_id AND chos1.cho_step_1_dni=chos2.cho_step_2_dni)
left join ga_cho_step_3 as chos3 on (chos1.cho_step_1_session_id=chos3.cho_step_3_session_id AND chos1.cho_step_1_dni=chos3.cho_step_3_dni)
left join ga_cho_purchase as chop on (chos1.cho_step_1_session_id=chop.cho_purchase_session_id AND chos1.cho_step_1_dni=chop.cho_purchase_dni)
full join sf_ordenes as sfo on (chos1.cho_step_1_dni = sfo.sf_dni_hasheado)
group by all
;