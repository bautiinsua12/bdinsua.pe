
DECLARE v_fecha_inicio DATE DEFAULT DATE '2026-04-01';
DECLARE v_fecha_fin DATE DEFAULT DATE '2026-04-30';

WITH ft_parque AS (
  SELECT
    pa.ProductoAdquiridoNumeroLinea AS linea,
    pa.PersonaDocumentoNumero AS dni,
    pa.ClienteSegmento1Nombre AS segmento,
    pa.DomicilioCascadaProvincia AS provincia, 
    pa.DomicilioCascadaLocalidad AS localidad,
  FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque_unificado` pa
  WHERE pa.FechaEntidad BETWEEN DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY) AND CURRENT_DATE()
),

flujos AS (
  SELECT
    DATE(a.event_date) AS fecha,
    a.user_pseudo_id,
    a.user_id,
    b.dni,
    b.linea, 
    b.segmento,
    b.provincia, 
    b.localidad, 
    a.device.category AS device_category,
    a.device.operating_system AS device_os,
    --a.session_traffic_source_last_click.manual_campaign.campaign_name AS campania,
    CASE
      WHEN REGEXP_CONTAINS(LOWER(a.session_traffic_source_last_click.manual_campaign.campaign_name), 'mcp') THEN 'modulo autogestion'
      WHEN REGEXP_CONTAINS(LOWER(a.session_traffic_source_last_click.manual_campaign.campaign_name), 'menu_hamburguesa') THEN 'menu mi cuenta'
      ELSE a.session_traffic_source_last_click.manual_campaign.campaign_name
      END AS campania,
    CASE
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') IN ('facturacion', 'factura online', 'mis facturas', 'historial de facturas') THEN 'facturacion'
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') IN ('mi wifi', 'extensores') THEN 'wifi'
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') IN ('soporte tecnico', 'diagnostico del servicio') THEN 'soporte tecnico'
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') IN ('mi perfil', 'cambio de titularidad', 'seguridad', 'baja de servicio') THEN 'mi perfil'
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') = 'seccion beneficios' THEN 'beneficios'
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') = 'seguimiento de envio' THEN 'seguimiento de envio'
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') = 'mis servicios' THEN 'mis servicios'
      WHEN (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') = 'compra de pack' THEN 'compra de packs'
      ELSE (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow')
    END AS flujos_navegados,
    a.event_timestamp
  FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events` a
LEFT JOIN ft_parque b
  ON (
    (SELECT ep.value.string_value FROM UNNEST(a.event_params) ep WHERE ep.key = 'context_account_id') = TO_HEX(SHA256(CAST(b.linea AS STRING)))
    OR a.user_id = TO_HEX(SHA256(CAST(b.dni AS STRING)))
  )
  WHERE CAST(a.event_date AS DATE) BETWEEN v_fecha_inicio AND v_fecha_fin
    AND a.event_name IN ('page_view', 'ui_interaction', 'screen')
    AND a.device.web_info.hostname = 'mipersonal.personal.com.ar'
    AND a.session_traffic_source_last_click.manual_campaign.medium LIKE 'home'
    AND (SELECT value.string_value FROM UNNEST(a.event_params) WHERE KEY = 'flow') IN (
      'facturacion',
      'factura online',
      'historial de facturas',
      'mi wifi',
      'extensores',
      'soporte tecnico',
      'diagnostico del servicio',
      'mi perfil',
      'cambio de titularidad',
      'seguridad',
      'baja de servicio',
      'seccion beneficios',
      'compra de pack',
      'seguimiento de envio',
      'mis servicios',
      'mis facturas')
  QUALIFY ROW_NUMBER() OVER (PARTITION BY a.user_pseudo_id, flujos_navegados ORDER BY a.event_timestamp ASC) = 1
)

SELECT
  user_pseudo_id,
  ANY_VALUE(dni) AS dni,
  ANY_VALUE(dni) IS NOT NULL AS identificacion,
  ANY_VALUE(linea) AS linea,
  ANY_VALUE(segmento) AS segmento,
  ANY_VALUE(provincia) AS provincia,
  ANY_VALUE(localidad) AS localidad,
  STRING_AGG(DISTINCT device_category, ', ') AS device_category,
  STRING_AGG(DISTINCT device_os, ', ') AS device_os,
  STRING_AGG(DISTINCT campania, ', ') AS componente,
  STRING_AGG(flujos_navegados, ' > ' ORDER BY event_timestamp ASC) AS flujos_navegados,
  STRING_AGG(FORMAT_TIMESTAMP('%H:%M:%S', event_timestamp, 'America/Argentina/Buenos_Aires'), ' > ' ORDER BY event_timestamp ASC) AS horarios
FROM flujos
GROUP BY user_pseudo_id
ORDER BY user_pseudo_id