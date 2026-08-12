DECLARE v_fecha_inicio DATE DEFAULT DATE_TRUNC(DATE_SUB(CURRENT_DATE("America/Argentina/Buenos_Aires"), INTERVAL 1 MONTH), MONTH);
DECLARE v_fecha_fin DATE DEFAULT DATE_SUB(DATE_TRUNC(CURRENT_DATE("America/Argentina/Buenos_Aires"), MONTH), INTERVAL 1 DAY);


INSERT INTO `telecom-bq.TEMP_eCommerce_e4.Cross_Seguimiento_de_Envio`


WITH ecommerce_web AS(


WITH


TIENDA_WEB AS(
SELECT DISTINCT
    DATE(event_timestamp, 'America/Argentina/Buenos_Aires') AS fecha_compra,
    user_pseudo_id AS cookie,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'telephone') AS linea_hash,
    items.item_name AS item_name,
    items.item_category2 AS item_category2
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events`
LEFT JOIN UNNEST(items) AS items
WHERE TIMESTAMP_TRUNC(event_timestamp, DAY, "America/Argentina/Buenos_Aires") BETWEEN TIMESTAMP(v_fecha_inicio, "America/Argentina/Buenos_Aires") AND TIMESTAMP(v_fecha_fin, "America/Argentina/Buenos_Aires")
    AND hostname = 'tienda.personal.com.ar'
    AND ecommerce.transaction_id IS NOT NULL
    AND ecommerce.transaction_id <> '(not set)'
    AND event_name = 'purchase'
    AND items.item_category LIKE '%producto%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') IN ('fan', 'full')
),

PERSONAL_WEB AS(
SELECT DISTINCT
    DATE(event_timestamp, 'America/Argentina/Buenos_Aires') AS fecha_navegacion_segenv,
    user_pseudo_id AS cookie,
    MAX(IF(event_name = 'click' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'link_domain') = 'mipersonalflow.go.link'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'link_classes') = 'comboaccess-button-link', TRUE, FALSE)) AS click_cta_ir_a_la_app,
    MAX(IF(event_name = 'ui_interaction' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'preguntas frecuentes'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'expand', TRUE, FALSE)) AS click_preguntas_frecuentes,
    IF(event_name = 'ui_interaction' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'preguntas frecuentes'     
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'expand',
    CONCAT(ARRAY_TO_STRING(ARRAY_AGG((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')),' - '),''), NULL) AS preguntas_frecuentes_clickeadas
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events`
LEFT JOIN UNNEST(items) AS items
WHERE TIMESTAMP_TRUNC(event_timestamp, DAY, "America/Argentina/Buenos_Aires") BETWEEN TIMESTAMP(v_fecha_inicio, "America/Argentina/Buenos_Aires") AND TIMESTAMP(DATE_ADD(v_fecha_fin, INTERVAL 10 DAY), "America/Argentina/Buenos_Aires")
    AND hostname IN ('www.personal.com.ar', 'personal.com.ar')
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%/seguimiento-de-pedido%'
GROUP BY event_timestamp, user_pseudo_id, event_name, event_params
)


SELECT
    a.fecha_compra, 
    a.linea_hash,
    a.item_name AS producto_comprado,
    a.item_category2 AS categoria_de_producto_comprado,
    b.fecha_navegacion_segenv,
    DATE_DIFF(b.fecha_navegacion_segenv, a.fecha_compra, DAY) AS Dias_hasta_navegar_seguimiento,
    MAX(IF(b.cookie IS NOT NULL, TRUE, FALSE)) AS flag_navega_seguimiento_de_pedido_web,
    MAX(IF(b.cookie IS NOT NULL, b.click_cta_ir_a_la_app, FALSE)) AS flag_click_cta_ir_a_la_app,
    MAX(IF(b.cookie IS NOT NULL, b.click_preguntas_frecuentes, FALSE)) AS flag_click_preguntas_frecuentes,
    MAX(IF(b.cookie IS NOT NULL, b.preguntas_frecuentes_clickeadas, NULL)) AS preguntas_frecuentes_clickeadas
FROM TIENDA_WEB a
LEFT JOIN PERSONAL_WEB b
    ON a.cookie = b.cookie
    AND a.fecha_compra <= b.fecha_navegacion_segenv
GROUP BY ALL
),


ecommerce_wsp AS(
WITH base AS (
  -- Recupero todas las conversaciones que hayan pasado por el menú de Tienda
SELECT DISTINCT 
    context_id,
    phone,
    DATE(event_datetime_art_start) AS fecha_conversacion,
    event_datetime_art_start
FROM `telecom-bq.proyecto_soluciones_conversacionales.ft_virtual_agent`, UNNEST(detail) AS detail
WHERE DATE(event_datetime_art_start) BETWEEN v_fecha_inicio AND DATE_ADD(v_fecha_fin, INTERVAL 10 DAY)
AND title_message = 'menu_tiendapersonal'
),


estados AS (
  -- Recupero todas las veces que se disparó un title de seguimiento
SELECT 
    context_id,
    phone,
    event_datetime_art_start,
    event_datetime_art AS hora_evento,
    CASE
    WHEN title_message = 'seguimiento_enpreparacion' THEN 'En preparación'
    WHEN title_message = 'seguimiento_encamino' THEN 'En camino'
    WHEN title_message = 'seguimiento_entregado' THEN 'Entregado'
    WHEN title_message = 'seguimiento_cancelado' THEN 'Cancelado'
    WHEN title_message = 'seguimiento_noencuentraenvio' THEN 'No encontrado'
    WHEN title_message = 'tiendapersonal_quierocomprar' THEN 'Quiero comprar'
    END AS evento
FROM `telecom-bq.proyecto_soluciones_conversacionales.ft_virtual_agent`, UNNEST(detail) AS detail
WHERE DATE(event_datetime_art_start) BETWEEN v_fecha_inicio AND DATE_ADD(v_fecha_fin, INTERVAL 10 DAY)
AND title_message IN (
    'seguimiento_enpreparacion',
    'seguimiento_encamino',
    'seguimiento_entregado',
    'seguimiento_cancelado',
    'seguimiento_noencuentraenvio',
    'tiendapersonal_quierocomprar'
    )
),


cortes AS (
  -- Marco cada vez que haya un cambio de evento dentro de la conversación
SELECT
    context_id,
    phone,
    event_datetime_art_start,
    hora_evento,
    evento,
    CASE
    WHEN evento != LAG(evento) OVER (PARTITION BY context_id, phone, event_datetime_art_start ORDER BY hora_evento)
    THEN 1 ELSE 0
    END AS corte
FROM estados
),


bloques_eventos AS (
  -- Asigno un id de bloque a cada secuencia continua de un mismo evento
SELECT
    context_id,
    phone,
    event_datetime_art_start,
    hora_evento,
    evento,
    SUM(corte) OVER (PARTITION BY context_id, phone, event_datetime_art_start ORDER BY hora_evento ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS bloque_id
FROM cortes
),


conteo_eventos AS (
  -- Un bloque = un conteo por evento
SELECT 
    context_id,
    phone,
    event_datetime_art_start,
    evento,
    COUNT(DISTINCT bloque_id) AS repeticiones
FROM bloques_eventos
GROUP BY context_id, phone, event_datetime_art_start, evento
)


SELECT
    TO_HEX(SHA256(phone)) AS linea_hash,
    DATE(event_datetime_art_start) AS event_datetime_art_start,
    SUM(CASE WHEN evento = 'En preparación' THEN repeticiones ELSE 0 END) AS en_preparacion,
    SUM(CASE WHEN evento = 'En camino' THEN repeticiones ELSE 0 END) AS en_camino,
    SUM(CASE WHEN evento = 'Entregado' THEN repeticiones ELSE 0 END) AS entregado,
    SUM(CASE WHEN evento = 'Cancelado' THEN repeticiones ELSE 0 END) AS cancelado,
    SUM(CASE WHEN evento = 'No encontrado' THEN repeticiones ELSE 0 END) AS no_encontrado,
    SUM(CASE WHEN evento = 'Quiero comprar' THEN repeticiones ELSE 0 END) AS quiero_comprar
FROM conteo_eventos
GROUP BY phone, event_datetime_art_start
ORDER BY event_datetime_art_start, phone
),


ecommerce_app AS(

WITH paso_1 AS (
  -- Paso 1: view_item_list "en curso"
SELECT DISTINCT
    DATE(event_timestamp, 'America/Argentina/Buenos_Aires') AS fecha,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'context_account_id') AS linea_hash,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') AS section_paso1
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events`
WHERE DATE(event_timestamp, 'America/Argentina/Buenos_Aires') BETWEEN v_fecha_inicio AND DATE_ADD(v_fecha_fin, INTERVAL 10 DAY)
    AND event_name = 'view_item_list'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'flow') = 'seguimiento de envio'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'mis pedidos'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') = 'en curso'
    AND hostname IN ('mipersonal.personal.com.ar')
),


paso_2 AS (
  -- Paso 2: Último estado visto
SELECT
    fecha,
    inea_hash,
    section_paso2
FROM (
    SELECT
    DATE(event_timestamp, 'America/Argentina/Buenos_Aires') AS fecha,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'context_account_id') AS linea_hash,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') AS section_paso2,
    ROW_NUMBER() OVER (PARTITION BY DATE(event_timestamp, 'America/Argentina/Buenos_Aires'), (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'context_account_id') ORDER BY event_timestamp DESC) AS rn
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events`
WHERE DATE(event_timestamp, 'America/Argentina/Buenos_Aires') BETWEEN v_fecha_inicio AND DATE_ADD(v_fecha_fin, INTERVAL 10 DAY)
    AND event_name = 'screen'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name') = 'mis pedidos'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'flow') = 'seguimiento de envio'
    AND hostname IN ('mipersonal.personal.com.ar')
)
WHERE rn = 1
)

SELECT
    p1.fecha,
    p1.linea_hash,
    p1.section_paso1,
    COALESCE(p2.section_paso2, 'sin paso 2') AS section_paso2
FROM paso_1 p1
LEFT JOIN paso_2 p2
  ON p1.linea_hash = p2.linea_hash
  AND p1.fecha = p2.fecha
ORDER BY p1.fecha, p1.linea_hash
)


SELECT a.*,
    b.event_datetime_art_start AS fecha_wsp,
    DATE_DIFF(b.event_datetime_art_start, a.fecha_compra, DAY) AS dias_hasta_consultar_wsp,
    b.en_preparacion,
    b.en_camino,
    b.entregado,
    b.cancelado,
    b.no_encontrado,
    b.quiero_comprar,
    c.fecha AS fecha_app,
    DATE_DIFF(c.fecha, a.fecha_compra, DAY) AS dias_hasta_consultar_app,
    c.section_paso1,
    c.section_paso2
FROM ecommerce_web a
LEFT JOIN ecommerce_wsp b
    ON a.linea_hash = b.linea_hash
    AND a.fecha_compra <= b.event_datetime_art_start
LEFT JOIN ecommerce_app c
    ON a.linea_hash = c.linea_hash
    AND a.fecha_compra <= c.fecha