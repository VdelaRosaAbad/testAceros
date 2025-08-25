#!/bin/bash
# 📊 Script de monitoreo en tiempo real para BigQuery Ultra-Fast CSV Loader
# Monitorea el progreso de la carga y el uso de recursos

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Función para imprimir con colores
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_success() {
    echo -e "${CYAN}[SUCCESS]${NC} $1"
}

print_header() {
    echo -e "${PURPLE}================================${NC}"
    echo -e "${PURPLE}$1${NC}"
    echo -e "${PURPLE}================================${NC}"
}

# Configuración
WORK_DIR="/mnt/nvme/csv_work"
if [ ! -d "$WORK_DIR" ]; then
    WORK_DIR="/tmp/csv_work"
fi

# Función para mostrar progreso de división
show_split_progress() {
    echo ""
    print_header "📊 PROGRESO DE DIVISIÓN"
    
    if [ -d "$WORK_DIR" ]; then
        cd "$WORK_DIR"
        
        # Contar archivos creados
        TOTAL_CHUNKS=$(ls challenge_split_*.csv.gz 2>/dev/null | wc -l)
        
        if [ $TOTAL_CHUNKS -gt 0 ]; then
            print_success "Total de chunks creados: $TOTAL_CHUNKS"
            
            # Mostrar información de archivos
            echo ""
            echo "📁 Archivos de chunks:"
            ls -lh challenge_split_*.csv.gz 2>/dev/null | head -10
            
            if [ $TOTAL_CHUNKS -gt 10 ]; then
                echo "... y $((TOTAL_CHUNKS - 10)) archivos más"
            fi
            
            # Calcular tamaño total
            TOTAL_SIZE=$(du -ch challenge_split_*.csv.gz 2>/dev/null | tail -1 | cut -f1)
            echo ""
            echo "💾 Tamaño total de chunks: $TOTAL_SIZE"
        else
            print_warning "No se han creado chunks aún"
        fi
    else
        print_error "Directorio de trabajo no encontrado: $WORK_DIR"
    fi
}

# Función para mostrar progreso de subida
show_upload_progress() {
    echo ""
    print_header "📤 PROGRESO DE SUBIDA"
    
    # Verificar si hay archivos en GCS
    if command -v gsutil &> /dev/null; then
        # Obtener bucket y directorio desde la configuración del script principal
        TARGET_BUCKET="desafio-deacero-143d30a0-d8f8-4154-b7df-1773cf286d32"
        TARGET_DIR="ultra_fast_data"
        
        echo "🔍 Verificando archivos en Cloud Storage..."
        echo "Bucket: gs://$TARGET_BUCKET/$TARGET_DIR/"
        
        # Contar archivos en GCS
        GCS_FILES=$(gsutil ls "gs://$TARGET_BUCKET/$TARGET_DIR/" 2>/dev/null | wc -l)
        
        if [ $GCS_FILES -gt 0 ]; then
            print_success "Archivos en Cloud Storage: $GCS_FILES"
            
            # Mostrar algunos archivos
            echo ""
            echo "📁 Archivos en GCS:"
            gsutil ls "gs://$TARGET_BUCKET/$TARGET_DIR/" 2>/dev/null | head -5
            
            if [ $GCS_FILES -gt 5 ]; then
                echo "... y $((GCS_FILES - 5)) archivos más"
            fi
        else
            print_warning "No hay archivos en Cloud Storage aún"
        fi
    else
        print_error "gsutil no está disponible"
    fi
}

# Función para mostrar uso de recursos del sistema
show_system_resources() {
    echo ""
    print_header "💻 RECURSOS DEL SISTEMA"
    
    # Uso de CPU
    echo "🖥️  CPU:"
    top -bn1 | grep "Cpu(s)" | awk '{print "   Uso: " $2}' | head -1
    
    # Uso de memoria
    echo "🧠 Memoria:"
    free -h | grep "Mem:" | awk '{print "   Total: " $2 " | Usado: " $3 " | Libre: " $4}'
    
    # Uso de disco
    echo "💾 Disco:"
    df -h / | tail -1 | awk '{print "   /: " $3 " de " $2 " usado (" $5 ")"}'
    
    if [ -d "/mnt/nvme" ]; then
        df -h /mnt/nvme | tail -1 | awk '{print "   /mnt/nvme: " $3 " de " $2 " usado (" $5 ")"}'
    fi
    
    # Procesos activos relacionados
    echo ""
    echo "🔄 Procesos activos:"
    echo "   parallel: $(ps aux | grep parallel | grep -v grep | wc -l)"
    echo "   pigz: $(ps aux | grep pigz | grep -v grep | wc -l)"
    echo "   gsutil: $(ps aux | grep gsutil | grep -v grep | wc -l)"
    echo "   bq: $(ps aux | grep bq | grep -v grep | wc -l)"
}

# Función para mostrar logs en tiempo real
show_realtime_logs() {
    echo ""
    print_header "📝 LOGS EN TIEMPO REAL"
    
    echo "🔍 Últimos logs del sistema (últimos 10):"
    tail -10 /var/log/syslog 2>/dev/null | grep -E "(gsutil|bq|parallel|pigz)" || echo "   No hay logs relevantes recientes"
    
    echo ""
    echo "📊 Logs de Google Cloud (últimos 5):"
    gcloud logging read "resource.type=gce_instance" --limit=5 --format="table(timestamp,severity,textPayload)" 2>/dev/null || echo "   No hay logs de Google Cloud disponibles"
}

# Función para mostrar estado de BigQuery
show_bigquery_status() {
    echo ""
    print_header "🎯 ESTADO DE BIGQUERY"
    
    if command -v bq &> /dev/null; then
        # Verificar si la tabla existe
        DATASET="InformacionAceros"
        TABLE="transactions"
        
        echo "🔍 Verificando tabla: $DATASET.$TABLE"
        
        if bq show "$DATASET.$TABLE" &> /dev/null; then
            print_success "✅ Tabla existe"
            
            # Mostrar información de la tabla
            echo ""
            echo "📋 Información de la tabla:"
            bq show "$DATASET.$TABLE" | grep -E "(Table ID|Type|Time Partitioning|Clustering|Labels|Schema)"
            
            # Contar filas
            echo ""
            echo "📊 Contando filas..."
            bq query --use_legacy_sql=false "SELECT COUNT(*) as total_rows FROM \`$DATASET.$TABLE\`" 2>/dev/null || echo "   Error al contar filas"
        else
            print_warning "⚠️  Tabla no existe aún"
        fi
    else
        print_error "❌ bq no está disponible"
    fi
}

# Función para monitoreo continuo
continuous_monitoring() {
    echo ""
    print_header "🔄 MONITOREO CONTINUO"
    echo "Presiona Ctrl+C para detener el monitoreo"
    echo ""
    
    while true; do
        clear
        print_header "📊 MONITOREO EN TIEMPO REAL - $(date)"
        
        show_split_progress
        show_upload_progress
        show_system_resources
        show_bigquery_status
        
        echo ""
        echo "🔄 Actualizando en 10 segundos... (Ctrl+C para detener)"
        sleep 10
    done
}

# Función para mostrar resumen completo
show_complete_summary() {
    clear
    print_header "📊 RESUMEN COMPLETO DEL SISTEMA"
    
    show_split_progress
    show_upload_progress
    show_system_resources
    show_bigquery_status
    
    echo ""
    print_header "🎯 RECOMENDACIONES"
    
    # Verificar si hay problemas
    if [ -d "$WORK_DIR" ]; then
        cd "$WORK_DIR"
        TOTAL_CHUNKS=$(ls challenge_split_*.csv.gz 2>/dev/null | wc -l)
        
        if [ $TOTAL_CHUNKS -eq 0 ]; then
            echo "⚠️  No se han creado chunks aún. Verifica que el proceso de división esté ejecutándose."
        elif [ $TOTAL_CHUNKS -lt 10 ]; then
            echo "🔄 Proceso de división en curso. Chunks creados: $TOTAL_CHUNKS"
        else
            echo "✅ División completada. Total de chunks: $TOTAL_CHUNKS"
        fi
    fi
    
    # Verificar recursos
    MEMORY_USAGE=$(free | grep Mem | awk '{printf "%.1f", $3/$2 * 100.0}')
    if (( $(echo "$MEMORY_USAGE > 80" | bc -l) )); then
        echo "⚠️  Uso de memoria alto: ${MEMORY_USAGE}%. Considera aumentar la RAM de la VM."
    fi
    
    DISK_USAGE=$(df / | tail -1 | awk '{print $5}' | sed 's/%//')
    if [ $DISK_USAGE -gt 80 ]; then
        echo "⚠️  Uso de disco alto: ${DISK_USAGE}%. Considera limpiar archivos temporales."
    fi
}

# Función principal
main() {
    case "${1:-summary}" in
        "split")
            show_split_progress
            ;;
        "upload")
            show_upload_progress
            ;;
        "system")
            show_system_resources
            ;;
        "logs")
            show_realtime_logs
            ;;
        "bigquery")
            show_bigquery_status
            ;;
        "continuous")
            continuous_monitoring
            ;;
        "summary"|*)
            show_complete_summary
            ;;
    esac
}

# Mostrar ayuda si se solicita
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    echo "📊 BigQuery Ultra-Fast CSV Loader - Script de Monitoreo"
    echo ""
    echo "Uso: $0 [OPCIÓN]"
    echo ""
    echo "Opciones:"
    echo "  split      - Mostrar progreso de división"
    echo "  upload     - Mostrar progreso de subida"
    echo "  system     - Mostrar recursos del sistema"
    echo "  logs       - Mostrar logs en tiempo real"
    echo "  bigquery   - Mostrar estado de BigQuery"
    echo "  continuous - Monitoreo continuo (actualiza cada 10s)"
    echo "  summary    - Resumen completo (por defecto)"
    echo "  -h, --help - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0              # Resumen completo"
    echo "  $0 continuous   # Monitoreo continuo"
    echo "  $0 split        # Solo progreso de división"
    exit 0
fi

# Ejecutar función principal
main "$@"
