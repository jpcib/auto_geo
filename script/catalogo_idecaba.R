library(sf) # simple features packages for handling vector GIS data
library(httr) # generic webservice package
library(tidyverse) # a suite of packages for data wrangling, transformation, plotting, ...
library(ows4R) # interface for OGC webservices
# install.packages("ows4R")
library(jsonlite)


# Conexión al servicio WFS
# wfs_dir <- "https://geoserver.buenosaires.gob.ar/geoserver/catalogo_og_130/wfs"
wfs_dir <- "https://geoserver-dev.gcba.gob.ar/geoserver/catalogo_og_130/wfs"
bwk_client <- WFSClient$new(wfs_dir, serviceVersion = "2.0.0")

# Obtener capacidades y feature types
caps <- bwk_client$getCapabilities()
feature_types <- caps$getFeatureTypes()

# Extraer nombres y títulos (esto ya lo tenía)
layer_names <- sapply(feature_types, function(x) x$getName())
layer_titles <- sapply(feature_types, function(x) x$getTitle())
layer_catalog <- data.frame(Name = layer_names, Title = layer_titles)
write.csv(layer_catalog, "data/catalogo_idecaba_10-12-2025.csv", row.names = FALSE)

# Extraer metadatos detallados de cada capa
all_layers_metadata <- list()

for (i in seq_along(feature_types)) {
  ft <- feature_types[[i]]
  layer_name <- ft$getName()
  
  cat("Procesando:", layer_name, "\n")
  
  tryCatch({
    # Obtener descripción del feature type
    desc <- ft$getDescription()
    
    # Información básica de la capa
    layer_info <- list(
      name = layer_name,
      title = ft$getTitle(),
      abstract = ft$getAbstract(),
      keywords = if(!is.null(ft$getKeywords())) ft$getKeywords() else NA,
      default_crs = if(!is.null(ft$getDefaultCRS())) ft$getDefaultCRS() else NA,
      wgs84_bbox = if(!is.null(ft$getBoundingBox())) ft$getBoundingBox() else NA
    )
    
    # Extraer información de columnas/atributos
    if (!is.null(desc) && nrow(desc) > 0) {
      cols_metadata <- lapply(1:nrow(desc), function(j) {
        list(
          name = desc$name[j],
          type = desc$type[j],
          min_occurs = if("minOccurs" %in% names(desc)) desc$minOccurs[j] else NA,
          max_occurs = if("maxOccurs" %in% names(desc)) desc$maxOccurs[j] else NA,
          nillable = if("nillable" %in% names(desc)) desc$nillable[j] else NA
        )
      })
      layer_info$columns <- cols_metadata
    } else {
      layer_info$columns <- list()
    }
    
    all_layers_metadata[[layer_name]] <- layer_info
    
  }, error = function(e) {
    cat("  Error en", layer_name, ":", e$message, "\n")
    all_layers_metadata[[layer_name]] <- list(
      name = layer_name,
      title = ft$getTitle(),
      abstract = ft$getAbstract(),
      error = e$message
    )
  })
}

# Guardar metadatos en formato JSON
library(jsonlite)
write_json(all_layers_metadata, 
           "0_data/metadatos_completos_idecaba.json", 
           pretty = TRUE, 
           auto_unbox = TRUE)

# Crear un dataframe con resumen de columnas por capa
columns_summary <- do.call(rbind, lapply(names(all_layers_metadata), function(ln) {
  meta <- all_layers_metadata[[ln]]
  if (!is.null(meta$columns) && length(meta$columns) > 0) {
    do.call(rbind, lapply(meta$columns, function(col) {
      data.frame(
        layer_name = ln,
        layer_title = meta$title,
        column_name = col$name,
        column_type = col$type,
        stringsAsFactors = FALSE
      )
    }))
  } else {
    data.frame(
      layer_name = ln,
      layer_title = meta$title,
      column_name = NA,
      column_type = NA,
      stringsAsFactors = FALSE
    )
  }
}))

write.csv(columns_summary, 
          "0_data/columnas_por_capa_idecaba.csv", 
          row.names = FALSE)

# Crear resumen legible
cat("\n=== RESUMEN DE METADATOS ===\n")
cat("Total de capas:", length(all_layers_metadata), "\n")
cat("Capas con columnas:", sum(sapply(all_layers_metadata, function(x) 
  !is.null(x$columns) && length(x$columns) > 0)), "\n")

print(head(columns_summary, 20))



sample_data <- bwk_client$getFeatures(layer_name, count = 1)
if (!is.null(sample_data)) {
  column_names <- names(sample_data)
  column_types <- sapply(sample_data, class)
}
