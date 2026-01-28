# Instalar el paquete si no lo tienes
# install.packages("ows4R")
library(ows4R)
library(sf)

# 1. Conectar al servicio WFS
url_wfs <- "https://geoserver-dev.gcba.gob.ar/geoserver/catalogo_og_130/wfs"
wfs_client <- WFSClient$new(url_wfs, serviceVersion = "2.0.0")

# 2. Obtener metadatos del servicio
capabilities <- wfs_client$getCapabilities()

# Ver información general
capabilities$getServiceIdentification()
capabilities$getServiceProvider()

# Listar todas las capas disponibles
feature_types <- wfs_client$getFeatureTypes()
# print(feature_types)
print(feature_types[[2]])

library(tidyverse)


feature_types[[1]]$getFeatures()
feature_types[[1]]$getKeywords()
feature_types[[1]]$getTitle()
# feature_types[[1]]$

# Extraer nombres y títulos (esto ya lo tenía)
layer_names <- sapply(feature_types, function(x) x$getName())
layer_titles <- sapply(feature_types, function(x) x$getTitle())
layer_catalog <- data.frame(Name = layer_names, Title = layer_titles)
