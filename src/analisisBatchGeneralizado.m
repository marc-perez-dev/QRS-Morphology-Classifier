function [T_resultados, stats_global] = analisisBatchGeneralizado(records, varargin)
% ANALISISBATCHGENERALIZADO Evalúa la clasificación multiclase (N, L, R, V...)
%
%   Entradas:
%       records: Celda con los nombres de los registros (ej. {'109', '111'})
%
%   Parámetros opcionales (Pares Nombre-Valor):
%       'UmbralDist': Umbral de distancia para Leader Clustering (def: 1.0)
%       'Filtrar': Booleano para activar filtrado (def: false)
%       'UsarRitmo': Booleano para refinamiento por ritmo R-R (def: false)
%       'VentanaPre': Muestras pre-R para segmentación (def: 80)
%       'VentanaPost': Muestras post-R para segmentación (def: 80)
%       'RitmoVentana': Latidos previos para media de ritmo (def: 10)
%       'RitmoUmbral': Porcentaje de intervalo R-R para prematuridad (def: 0.85)

% 0. Configuración de parámetros (inputParser)
p = inputParser;
addRequired(p, 'records');
addParameter(p, 'UmbralDist', 1.0);
addParameter(p, 'Filtrar', false);
addParameter(p, 'UsarRitmo', false);
addParameter(p, 'VentanaPre', 80);
addParameter(p, 'VentanaPost', 80);
addParameter(p, 'RitmoVentana', 10);
addParameter(p, 'RitmoUmbral', 0.85);

parse(p, records, varargin{:});
res = p.Results; % Acceso abreviado a los resultados

% Inicializamos acumuladores globales
etiquetas_todas_reales = [];
etiquetas_todas_pred = [];

% Para la tabla de resultados por registro
acc_por_registro = zeros(length(records), 1);
num_latidos_por_registro = zeros(length(records), 1);

fprintf('\nIniciando Análisis Batch Generalizado (Multiclase)...\n');

for i = 1:length(records)
    rec = records{i};
    fprintf('Procesando registro %s... ', rec);
    
    % 1. Cargar datos
    path_rec = fullfile('data', [rec '.dat']);
    ECG = leedatos(path_rec);
    fs = ECG.fs;
    
    % 1.1 Filtrar señal (opcional, silenciamos gráficas para el batch)
    if res.Filtrar
        ECG = FiltrarSenyal(ECG, [], [], [], false);
    end
    
    % 2. Segmentar latidos (usando parámetros configurados)
    [latidos, valid_indices] = enventanaQRS(ECG, res.VentanaPre, res.VentanaPost);
    
    % 3. Extraer características (Incluye el nuevo Width!)
    [features, ~] = ExtraeCaracteristicas(latidos, fs);
    
    % 4. Clasificar por Leader Clustering (Features)
    [tipo_QRS, ~, ~] = ClasificaCaracteristicas(latidos, features, res.UmbralDist);
    
    % 5. Asignación Automática Generalizada (Multiclase)
    % Usamos ECG.tipoQRS filtrado por los latidos válidos segmentados
    GT = ECG.tipoQRS(valid_indices);
    GT = GT(:); % Asegurar vector columna
    
    % Si no hay anotaciones de latidos, saltamos el registro
    if isempty(GT)
        fprintf('SKIP (Sin anotaciones validas)\n');
        continue;
    end
    
    pred = AsignacionAutomaticaGeneralizada(tipo_QRS, GT);
    
    % 5.1 Refinamiento por Ritmo (Opcional)
    % Si se activa, usamos el ritmo R-R para detectar prematuros que la
    % morfología (Leader Clustering) haya clasificado como 'N'.
    if res.UsarRitmo
        % Detectamos prematuros rítmicamente
        [indices_prematuros_R, ~, ~] = DetectaPrematurosRritmico(ECG, ...
            res.RitmoVentana, res.RitmoUmbral, false);
        
        % Mapeamos los índices de prematuros (referidos a ECG.R) a nuestra 
        % selección de latidos segmentados (valid_indices)
        es_prematuro_en_validos = ismember(valid_indices, indices_prematuros_R);
        
        % Reclasificamos: Si es morfológicamente 'N' pero rítmicamente prematuro -> 'A'
        idx_A = (pred == 'N') & es_prematuro_en_validos';
        pred(idx_A) = 'A';
    end
    
    % 6. Acumular para estadísticas globales
    etiquetas_todas_reales = [etiquetas_todas_reales; GT];
    etiquetas_todas_pred = [etiquetas_todas_pred; pred];
    
    % 7. Métricas individuales del registro (Precisión simple)
    aciertos = sum(GT == pred);
    acc_por_registro(i) = (aciertos / length(GT)) * 100;
    num_latidos_por_registro(i) = length(GT);
    
    fprintf('OK (Acc: %.2f%%)\n', acc_por_registro(i));
end

% --- Generación de Resultados Globales ---

% Convertimos a string y eliminamos espacios extra (o nulos)
reales_str = strtrim(string(etiquetas_todas_reales));
pred_str = strtrim(string(etiquetas_todas_pred));

% Filtrar entradas que hayan quedado vacías (anotaciones no válidas en MIT-BIH)
validos = (reales_str ~= "") & (pred_str ~= "");
reales_str = reales_str(validos);
pred_str = pred_str(validos);

% Obtener etiquetas únicas válidas
clases = unique([reales_str; pred_str]);
clases(clases == "") = []; % Doble seguridad

% Crear la matriz de confusión (Filas: Real, Columnas: Predicho)
conf_matrix = confusionmat(reales_str, pred_str, 'Order', clases);

% Guardar estadísticas globales
stats_global.ConfMatrix = conf_matrix;
stats_global.Clases = clases;
stats_global.AccuracyTotal = (sum(diag(conf_matrix)) / sum(conf_matrix(:))) * 100;

% Crear tabla de resumen por registro
T_resultados = table(records', num_latidos_por_registro, acc_por_registro, ...
    'VariableNames', {'Registro', 'NumLatidos', 'Accuracy_pct'});

% Mostrar resumen en consola
fprintf('\n--- RESUMEN GLOBAL ---\n');
fprintf('Accuracy Global: %.2f%%\n', stats_global.AccuracyTotal);
fprintf('Clases detectadas: %s\n', strjoin(cellstr(clases), ', '));

% Visualizar Matriz de Confusión
figure;
s_filt = 'No'; if res.Filtrar, s_filt = 'Sí'; end
s_ritmo = 'No'; if res.UsarRitmo, s_ritmo = 'Sí'; end

titulo_gen = sprintf(['Matriz Global | UmbralDist: %.2f | Filtrar: %s | Ritmo: %s\n' ...
    'Ventana: [%d, %d] | RitmoParam: [%d, %.2f]'], ...
    res.UmbralDist, s_filt, s_ritmo, res.VentanaPre, res.VentanaPost, ...
    res.RitmoVentana, res.RitmoUmbral);

confusionchart(reales_str, pred_str, ...
    'Title', titulo_gen, ...
    'ColumnSummary','column-normalized', 'RowSummary','row-normalized', 'FontSize', 20);

end
