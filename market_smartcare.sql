


DECLARE v_mes_proceso DATE DEFAULT DATE_TRUNC(DATE_SUB(CURRENT_DATE(), INTERVAL 1 MONTH), MONTH);

CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Smartcare AS (

WITH
  -- Clientes activos
  base_clientes AS (
    SELECT DISTINCT
      IF(
        LENGTH(CAST(per.PersonaDocumentoNumero AS STRING)) = 11,
        SUBSTR(CAST(per.PersonaDocumentoNumero AS STRING), 3, 8),
        CAST(per.PersonaDocumentoNumero AS STRING)
      ) AS dni,
      CAST(pa.ProductoAdquiridoNumeroLinea AS STRING) AS linea
    FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque` pa
    INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta_m` cta
      ON pa.CuentaFacturacionSK = cta.CuentaSK
     AND pa.FechaEntidad = cta.FechaEntidad
    INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente_m` cte
      ON cta.ClienteSK = cte.ClienteSK
     AND cta.FechaEntidad = cte.FechaEntidad
    INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona_m` per
      ON cte.PersonaSK = per.PersonaSK
     AND cte.FechaEntidad = per.FechaEntidad
    WHERE pa.FechaEntidad = LAST_DAY(v_mes_proceso)
      AND pa.ProductoAdquiridoEstadoProvisionamientoNombre = 'ACTIVO'
  ),

  -- Compras reales del market (CRM / órdenes conciliadas)
  compradores_market AS (
    SELECT
      nro_documento AS dni,
      DATE_TRUNC(fecha_creacion, MONTH) AS mes_analisis,
      COUNT(DISTINCT id_transaccion) AS ordenes_generadas,
      SUM(IFNULL(cantidad_producto, 0)) AS productos_comprados_market,
      SUM(total_pagar) AS revenue_market
    FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
    WHERE DATE_TRUNC(fecha_creacion, MONTH) = v_mes_proceso
      AND flag_venta_conciliada IS TRUE
      AND nro_documento IS NOT NULL
      AND TRIM(nro_documento) != ''
    GROUP BY ALL
  ),

  -- Identidad del market (cruce user_pseudo_id <-> dni vía cookie)
  marketplace_identidad AS (
    SELECT
      b.dni,
      b.id_parque AS linea,
      a.user_pseudo_id
    FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events` a
    INNER JOIN `telecom-bq.TEMP_Digital_e4.web_cookies_repositorio` b
      ON a.user_pseudo_id = b.clientId_cookie
    WHERE DATE(a.event_timestamp, 'America/Argentina/Buenos_Aires')
            BETWEEN v_mes_proceso AND LAST_DAY(v_mes_proceso)
      AND a.hostname = 'market.personal.com.ar'
    QUALIFY ROW_NUMBER() OVER (
      PARTITION BY a.user_pseudo_id
      ORDER BY DATE(a.event_timestamp, 'America/Argentina/Buenos_Aires') DESC
    ) = 1
  ),

  -- Navegación del market (GA4)
  marketplace_activity AS (
    SELECT
      mi.dni,
      DATE_TRUNC(g.fecha, MONTH) AS mes_analisis,
      COUNT(DISTINCT g.session_id) AS sesiones_market,
      COUNT(DISTINCT g.fecha) AS dias_activos_market,
      SUM(IFNULL(g.items_viewed, 0)) AS productos_vistos_market,
      SUM(IFNULL(g.items_clicked_in_list, 0)) AS clicks_producto_market,
      COUNT(DISTINCT g.item_category2) AS categorias_distintas,
      MAX(g.fecha) AS ultima_visita_market
    FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Items_GA4` g
    INNER JOIN marketplace_identidad mi
      ON g.user_pseudo_id = mi.user_pseudo_id
    WHERE DATE_TRUNC(g.fecha, MONTH) = v_mes_proceso
    GROUP BY 1, 2
  ),

  -- Categoría preferida (por vistas)
  categoria_preferida AS (
    SELECT *
    FROM (
      SELECT
        dni,
        categoria_preferida,
        vistas,
        ROW_NUMBER() OVER (PARTITION BY dni ORDER BY vistas DESC) AS rn
      FROM (
        SELECT
          mi.dni,
          g.item_category2 AS categoria_preferida,
          SUM(IFNULL(g.items_viewed, 0)) AS vistas
        FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Items_GA4` g
        INNER JOIN marketplace_identidad mi
          ON g.user_pseudo_id = mi.user_pseudo_id
        WHERE DATE_TRUNC(g.fecha, MONTH) = v_mes_proceso
          AND g.item_category2 IS NOT NULL
        GROUP BY 1, 2
      )
    )
    WHERE rn = 1
  ),

  -- Marca preferida (usando affiliation del seller, no item_brand)
  marca_preferida AS (
    SELECT *
    FROM (
      SELECT
        dni,
        marca_preferida,
        vistas,
        ROW_NUMBER() OVER (PARTITION BY dni ORDER BY vistas DESC) AS rn
      FROM (
        SELECT
          mi.dni,
          g.affiliation AS marca_preferida,
          SUM(IFNULL(g.items_viewed, 0)) AS vistas
        FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Items_GA4` g
        INNER JOIN marketplace_identidad mi
          ON g.user_pseudo_id = mi.user_pseudo_id
        WHERE DATE_TRUNC(g.fecha, MONTH) = v_mes_proceso
          AND g.affiliation IS NOT NULL
        GROUP BY 1, 2
      )
    )
    WHERE rn = 1
  ),

  -- Navegación en sitios de competidores (Smartcare)
  competidores AS (
    SELECT
      bc.dni,
      v_mes_proceso AS mes_analisis,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%mercadolibre%' THEN 1 ELSE 0 END) AS cant_ml,
      SUM(
        CASE
          WHEN LOWER(sc.host) LIKE 'shop.samsung.com%'
            OR LOWER(sc.host) LIKE '%samshop%'
            OR LOWER(sc.host) LIKE 'members.samsung.com.ar%'
            OR LOWER(sc.host) LIKE 'estudiantes.samsung.com.ar%'
          THEN 1 ELSE 0
        END
      ) AS cant_samsung,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%fravega%' THEN 1 ELSE 0 END) AS cant_fravega,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%musimundo%' THEN 1 ELSE 0 END) AS cant_musimundo,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%cetrogar%' THEN 1 ELSE 0 END) AS cant_cetrogar,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%oncity%' THEN 1 ELSE 0 END) AS cant_oncity,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%easy.com.ar%' THEN 1 ELSE 0 END) AS cant_easy,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%garbarino.com%' THEN 1 ELSE 0 END) AS cant_garbarino,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%naldo.com.ar%' THEN 1 ELSE 0 END) AS cant_naldo,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%coto.com.ar%' THEN 1 ELSE 0 END) AS cant_coto,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%jumbo.com.ar%' THEN 1 ELSE 0 END) AS cant_jumbo,
      SUM(CASE WHEN LOWER(sc.host) LIKE '%disco.com.ar%' THEN 1 ELSE 0 END) AS cant_disco,
    FROM `teco-prod-datalake-8f6a.vw_smartcare.ufdr_streaming` sc
    INNER JOIN base_clientes bc
      ON sc.msisdn = bc.linea
    WHERE sc.fecha BETWEEN CAST(FORMAT_DATE('%Y%m%d', v_mes_proceso) AS INT64) AND CAST(FORMAT_DATE('%Y%m%d', LAST_DAY(v_mes_proceso)) AS INT64)
    GROUP BY 1, 2
  ),

  -- Convergencia
  convergencia AS (
    SELECT
      persona_documento_numero AS dni,
      DATE_TRUNC(FechaEntidad, MONTH) AS mes_foto,
      MAX(persona_tipo_numero_genero_sk) AS persona_tng_sk,
      MAX(segmento) AS segmento_convergencia,
      MAX(marca_convergente) AS es_convergente,
      MAX(CASE WHEN segmento = 'EMPLEADO' THEN 1 ELSE 0 END) AS es_empleado
    FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_convergencia`
    WHERE DATE_TRUNC(FechaEntidad, MONTH) = v_mes_proceso
    GROUP BY 1, 2
  ),

  -- CLTV
  cltv AS (
    SELECT *
    FROM (
      SELECT
        persona_tipo_numero_genero_sk AS persona_tng_sk,
        cluster AS cltv_cluster,
        DATE_TRUNC(FechaEntidad, MONTH) AS mes_foto,
        ROW_NUMBER() OVER (
          PARTITION BY persona_tipo_numero_genero_sk, DATE_TRUNC(FechaEntidad, MONTH)
          ORDER BY FechaEntidad DESC
        ) AS rn
      FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_segmentacion_cltv_m`
      WHERE DATE_TRUNC(FechaEntidad, MONTH) = v_mes_proceso
    )
    WHERE rn = 1
  )

-- Select final

SELECT DISTINCT
  bc.dni AS dni,
  v_mes_proceso AS mes_analisis,
  IFNULL(m.sesiones_market, 0) AS sesiones_market,
  IFNULL(m.dias_activos_market, 0) AS dias_activos_market,
  IFNULL(m.productos_vistos_market, 0) AS productos_vistos_market,
  IFNULL(m.clicks_producto_market, 0) AS clicks_producto_market,
  IFNULL(cm.ordenes_generadas, 0) AS ordenes_generadas,
  IFNULL(cm.productos_comprados_market, 0) AS productos_comprados_market,
  IFNULL(cm.revenue_market, 0) AS revenue_market,
  IFNULL(m.categorias_distintas, 0) AS categorias_distintas,
  m.ultima_visita_market,
  cp.categoria_preferida,
  mp.marca_preferida,

  CASE
    WHEN IFNULL(cm.productos_comprados_market, 0) > 0 THEN 'Comprador'
    WHEN IFNULL(m.clicks_producto_market, 0) >= 10 THEN 'Alta Intencion'
    WHEN IFNULL(m.productos_vistos_market, 0) >= 5 THEN 'Media Intencion'
    WHEN IFNULL(m.sesiones_market, 0) > 0 THEN 'Baja Intencion'
    ELSE 'Sin Actividad'
  END AS segmento_intencion_market,

  CASE
    WHEN IFNULL(m.sesiones_market, 0) = 0
     AND IFNULL(c.cant_ml, 0)
       + IFNULL(c.cant_samsung, 0)
       + IFNULL(c.cant_fravega, 0)
       + IFNULL(c.cant_musimundo, 0)
       + IFNULL(c.cant_cetrogar, 0)
       + IFNULL(c.cant_oncity, 0)
       + IFNULL(c.cant_easy, 0)
       + IFNULL(c.cant_garbarino, 0)
       + IFNULL(c.cant_naldo, 0)
       + IFNULL(c.cant_coto, 0)
       + IFNULL(c.cant_jumbo, 0)
       + IFNULL(c.cant_disco, 0) > 0
    THEN 1 ELSE 0
  END AS potencial_captacion_market,

  CASE WHEN IFNULL(m.sesiones_market, 0) > 0 THEN 1 ELSE 0 END AS flag_visito_market,

  c.cant_ml,
  c.cant_samsung,
  c.cant_fravega,
  c.cant_musimundo,
  c.cant_cetrogar,
  c.cant_oncity,
  c.cant_easy,
  c.cant_garbarino,
  c.cant_naldo,
  c.cant_coto,
  c.cant_jumbo,
  c.cant_disco,

  (
    IFNULL(c.cant_ml, 0)
    + IFNULL(c.cant_samsung, 0)
    + IFNULL(c.cant_fravega, 0)
    + IFNULL(c.cant_musimundo, 0)
    + IFNULL(c.cant_cetrogar, 0)
    + IFNULL(c.cant_oncity, 0)
    + IFNULL(c.cant_easy, 0)
    + IFNULL(c.cant_garbarino, 0)
    + IFNULL(c.cant_naldo, 0)
    + IFNULL(c.cant_coto, 0)
    + IFNULL(c.cant_jumbo, 0)
    + IFNULL(c.cant_disco, 0)
  ) AS interacciones_competidores,

  CASE
    WHEN (
      IFNULL(c.cant_ml, 0)
      + IFNULL(c.cant_samsung, 0)
      + IFNULL(c.cant_fravega, 0)
      + IFNULL(c.cant_musimundo, 0)
      + IFNULL(c.cant_cetrogar, 0)
      + IFNULL(c.cant_oncity, 0)
      + IFNULL(c.cant_easy, 0)
      + IFNULL(c.cant_garbarino, 0)
      + IFNULL(c.cant_naldo, 0)
      + IFNULL(c.cant_coto, 0)
      + IFNULL(c.cant_jumbo, 0)
      + IFNULL(c.cant_disco, 0)
    ) > 0
    THEN 1 ELSE 0
  END AS flag_navego_competidores,

  cv.segmento_convergencia,
  cv.es_convergente,
  cv.es_empleado,
  cl.cltv_cluster

FROM base_clientes bc
LEFT JOIN marketplace_activity m
  ON bc.dni = m.dni
LEFT JOIN compradores_market cm
  ON bc.dni = cm.dni
LEFT JOIN competidores c
  ON bc.dni = c.dni
LEFT JOIN categoria_preferida cp
  ON bc.dni = cp.dni
LEFT JOIN marca_preferida mp
  ON bc.dni = mp.dni
LEFT JOIN convergencia cv
  ON bc.dni = cv.dni
 AND cv.mes_foto = v_mes_proceso
LEFT JOIN cltv cl
  ON cv.persona_tng_sk = cl.persona_tng_sk
 AND cl.mes_foto = v_mes_proceso
ORDER BY ordenes_generadas DESC
)