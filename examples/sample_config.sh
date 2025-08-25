#!/bin/bash
# 🚀 Configuración de ejemplo para BigQuery Ultra-Fast CSV Loader
# Copia este archivo y personaliza las variables según tu proyecto

# =============================================================================
# CONFIGURACIÓN DEL PROYECTO GOOGLE CLOUD
# =============================================================================

# ID del proyecto de Google Cloud
export PROJECT_ID="tu-proyecto-id"

# Región y zona de Google Cloud
export REGION="us-central1"
export ZONE="us-central1-a"

# =============================================================================
# CONFIGURACIÓN DE CLOUD STORAGE
# =============================================================================

# Bucket origen (donde está tu archivo CSV)
export SOURCE_BUCKET="tu-bucket-origen"

# Nombre del archivo CSV comprimido
export SOURCE_FILE="tu-archivo.csv.gz"

# Bucket destino (donde se guardarán los chunks)
export TARGET_BUCKET="tu-bucket-destino"

# Directorio destino en el bucket
export TARGET_DIR="datos_procesados"

# =============================================================================
# CONFIGURACIÓN DE BIGQUERY
# =============================================================================

# ID del dataset
export DATASET="tu_dataset"

# Nombre de la tabla
export TABLE="tu_tabla"

# Ubicación del dataset (debe coincidir con tu región)
export DATASET_LOCATION="US"

# =============================================================================
# OPTIMIZACIONES DE VELOCIDAD
# =============================================================================

# Tamaño de chunks (recomendado: 1G para máxima velocidad)
export CHUNK_SIZE="1G"

# Número de jobs paralelos (recomendado: número de cores de tu VM)
export PARALLEL_JOBS=8

# Directorio de trabajo (usar SSD local si está disponible)
export WORK_DIR="/mnt/nvme/csv_work"

# =============================================================================
# CONFIGURACIÓN DE RED
# =============================================================================

# Configuración de gsutil para máxima velocidad
export GSUtil_PARALLEL_THRESHOLD="150M"
export GSUtil_COMPONENT_SIZE="50M"
export GSUtil_MAX_REQUESTS="100"
export GSUtil_THREAD_COUNT="24"

# =============================================================================
# CONFIGURACIÓN DE BIGQUERY LOAD
# =============================================================================

# Campos para clustering (mejora el rendimiento de consultas)
export CLUSTERING_FIELDS="campo1,campo2"

# Campo para particionamiento por fecha
export PARTITION_FIELD="fecha"

# Configuración de carga
export MAX_BAD_RECORDS="1000"
export SKIP_LEADING_ROWS="1"

# =============================================================================
# CONFIGURACIÓN DE MONITOREO
# =============================================================================

# Habilitar logs detallados
export VERBOSE_LOGGING="true"

# Intervalo de monitoreo (en segundos)
export MONITOR_INTERVAL="5"

# =============================================================================
# FUNCIÓN DE VALIDACIÓN
# =============================================================================

validate_config() {
    echo "🔍 Validando configuración..."
    
    # Verificar variables obligatorias
    if [ -z "$PROJECT_ID" ] || [ "$PROJECT_ID" = "tu-proyecto-id" ]; then
        echo "❌ Error: PROJECT_ID no está configurado"
        return 1
    fi
    
    if [ -z "$SOURCE_BUCKET" ] || [ "$SOURCE_BUCKET" = "tu-bucket-origen" ]; then
        echo "❌ Error: SOURCE_BUCKET no está configurado"
        return 1
    fi
    
    if [ -z "$TARGET_BUCKET" ] || [ "$TARGET_BUCKET" = "tu-bucket-destino" ]; then
        echo "❌ Error: TARGET_BUCKET no está configurado"
        return 1
    fi
    
    if [ -z "$DATASET" ] || [ "$DATASET" = "tu_dataset" ]; then
        echo "❌ Error: DATASET no está configurado"
        return 1
    fi
    
    if [ -z "$TABLE" ] || [ "$TABLE" = "tu_tabla" ]; then
        echo "❌ Error: TABLE no está configurado"
        return 1
    fi
    
    echo "✅ Configuración válida"
    return 0
}

# =============================================================================
# FUNCIÓN DE APLICACIÓN DE CONFIGURACIÓN
# =============================================================================

apply_config() {
    echo "🔧 Aplicando configuración..."
    
    # Establecer proyecto de Google Cloud
    gcloud config set project "$PROJECT_ID"
    
    # Configurar región
    gcloud config set compute/zone "$ZONE"
    gcloud config set compute/region "$REGION"
    
    # Crear archivo .boto optimizado
    cat > ~/.boto << EOF
[GSUtil]
parallel_composite_upload_threshold = ${GSUtil_PARALLEL_THRESHOLD}
parallel_composite_upload_component_size = ${GSUtil_COMPONENT_SIZE}
max_concurrent_requests = ${GSUtil_MAX_REQUESTS}
parallel_thread_count = ${GSUtil_THREAD_COUNT}
EOF
    
    echo "✅ Configuración aplicada"
}

# =============================================================================
# FUNCIÓN DE MOSTRAR CONFIGURACIÓN
# =============================================================================

show_config() {
    echo "📋 Configuración actual:"
    echo "=================================="
    echo "Proyecto: $PROJECT_ID"
    echo "Región: $REGION"
    echo "Zona: $ZONE"
    echo "Bucket origen: $SOURCE_BUCKET"
    echo "Archivo origen: $SOURCE_FILE"
    echo "Bucket destino: $TARGET_BUCKET"
    echo "Dataset: $DATASET"
    echo "Tabla: $TABLE"
    echo "Tamaño de chunks: $CHUNK_SIZE"
    echo "Jobs paralelos: $PARALLEL_JOBS"
    echo "=================================="
}

# =============================================================================
# USO
# =============================================================================

# Para usar esta configuración:
# 1. Copia este archivo: cp sample_config.sh my_config.sh
# 2. Edita las variables en my_config.sh
# 3. Ejecuta: source my_config.sh
# 4. Valida: validate_config
# 5. Aplica: apply_config
# 6. Muestra: show_config

# Ejemplo de uso:
# source sample_config.sh
# validate_config && apply_config
# show_config
