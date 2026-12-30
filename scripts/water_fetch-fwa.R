# water_fetch-fwa.R — cache mapped lakes, rivers and larger streams for cog_render-terrain.py (#88)
#
# Usage (from the repo root), once per change to the AOIs:
#   Rscript scripts/water_fetch-fwa.R
#
# Shorelines and bends are what a turned frame is judged on, and on a 30 m terrain model
# many frames show neither. The Freshwater Atlas owes nothing to any film. Over the extent
# of each cached DEM (data/dem/<aoi>.tif) this reads, from fwapg (`fresh::frs_db_conn()`),
# lakes of 1 ha and more, river polygons, and streams of order 3 and more, and writes them as
# WKB in EPSG:3005 to data/water/fwa.parquet (gitignored).

dems <- Sys.glob("data/dem/*.tif")
if (!length(dems)) stop("No terrain model under data/dem: run 01_fetch.R", call. = FALSE)
box <- vapply(dems, function(f) {
  r <- terra::rast(f)
  e <- terra::vect(terra::ext(r), crs = terra::crs(r))
  as.vector(terra::ext(terra::project(terra::densify(e, 5000), "EPSG:3005")))
}, numeric(4))
conn <- fresh::frs_db_conn()
ask <- function(from, where, box) {
  env <- sprintf("ST_MakeEnvelope(%.0f, %.0f, %.0f, %.0f, 3005)", box[1], box[3], box[2], box[4])
  DBI::dbGetQuery(conn, sprintf(
    "SELECT '%s' AS kind, encode(ST_AsBinary(ST_Force2D(geom)), 'hex') AS wkb FROM whse_basemapping.%s
     WHERE geom && %s AND %s", from, from, env, where))
}
out <- do.call(rbind, lapply(seq_len(ncol(box)), function(i) rbind(
  ask("fwa_lakes_poly", "area_ha >= 1", box[, i]),
  ask("fwa_rivers_poly", "true", box[, i]),
  ask("fwa_stream_networks_sp", "stream_order >= 3", box[, i]))))
DBI::dbDisconnect(conn)
out <- unique(out)
if (!all(c("fwa_lakes_poly", "fwa_rivers_poly", "fwa_stream_networks_sp") %in% out$kind)) {
  stop("A kind of water came back empty", call. = FALSE)
}
dir.create("data/water", showWarnings = FALSE)
arrow::write_parquet(out, "data/water/fwa.parquet")
print(table(out$kind))
