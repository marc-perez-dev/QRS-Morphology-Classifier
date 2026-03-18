function [T, statsGlobal] = analisisBatch(records, ruido, corregir, metodo, filtrar)
% ANALISISBATCH Análisis por lotes de clasificación de ECG.
% Procesa los registros indicados en records y genera una tabla resumen.

% Valores por defecto y manejo de entradas vacías
if nargin < 2 || isempty(ruido), ruido = 0; end
if nargin < 3 || isempty(corregir), corregir = false; end
if nargin < 4 || isempty(metodo), metodo = 'correlacion'; end
if nargin < 5 || isempty(filtrar), filtrar = false; end

% Inicializamos vectores para guardar los resultados de cada registro
n_records = length(records);
n_total = zeros(n_records, 1);
n_V = zeros(n_records, 1);
n_N = zeros(n_records, 1);
n_correctos = zeros(n_records, 1);
n_fp = zeros(n_records, 1);
n_fn = zeros(n_records, 1);
sens = zeros(n_records, 1);
espec = zeros(n_records, 1);

all_GT = []; 
all_pred = [];
mostrar_ejemplo = false;

for i = 1:n_records
    % fprintf('Procesando %s...\n', records{i});
    
    % Cargamos usando el nombre base con extensión .dat para que leedatos funcione correctamente
    fpath = fullfile('data', [records{i} '.dat']);
    ECG = leedatos(fpath);
    
    % Filtrar señal (opcional, silenciamos gráficas para el batch)
    if filtrar
        ECG = FiltrarSenyal(ECG, [], [], [], false);
    end
    
    % Guardar posiciones originales antes de añadir ruido para la visualización
    R_ground_truth = ECG.R;

    % Apply jitter if ruido is not zero
    if ruido ~= 0
        % Generar números aleatorios entre -ruido y +ruido
        % Por cada onda R, añadir un offset aleatorio
        ECG.R = ECG.R + randi([-ruido, ruido], size(ECG.R));
        R_ruido = ECG.R;
    end
    if corregir
        search_window_ms = 60;
        search_window = round((search_window_ms/1000) * ECG.fs);
        R_corregida = CorrigeR(ECG.senyal, ECG.R, search_window);
        ECG.R = R_corregida;
        if mostrar_ejemplo == false
            % Mostrar posiciones comparativas
            t = (0:length(ECG.senyal(1,:))-1)/ECG.fs; % tiempo en segundos para cada muestra del QRS
            figure
            plot(t,ECG.senyal(1,:))
            hold on;
            posiciones = t(R_ruido);
            posiciones_gt = t(R_ground_truth);
            posiciones_corregidas = t(R_corregida);
            xline(posiciones_gt, '--r', 'Label', 'Pico R');
            xline(posiciones, '--g', 'Label', 'Pico R con Ruido');
            xline(posiciones_corregidas, '--b', 'Label', 'Pico R corregido');
            title(sprintf('Comparación de Picos R (Ruido: \\pm%d muestras)', ruido));
            xlim([1.5 2.8])
            mostrar_ejemplo = true;
        end
    end
    
    
    
    % Enventanamos QRS
    [latidos, valid_R_original_indices] = enventanaQRS(ECG, 60, 60);
    
    if isempty(latidos)
        continue; 
    end

    % Clasificamos complejos según el método seleccionado
    if strcmpi(metodo, 'features')
        % Extraer características y clasificar con umbral (1.0 desviaciones típicas)
        [features, ~] = ExtraeCaracteristicas(latidos, ECG.fs);
        [tipo_QRS, ~, ~] = ClasificaCaracteristicas(latidos, features, 1.0);
    else
        % Método por defecto: Correlación (forma de onda)
        [tipo_QRS, ~, ~] = ClasificaComplejos(latidos);
    end
    
    % Obtenemos Ground Truth binario (1 para 'V', 0 para el resto)
    % Usamos valid_R_original_indices para asegurar que las etiquetas GT corresponden
    % a los latidos que realmente fueron enventanados.
    gt = (ECG.tipoQRS(valid_R_original_indices) == 'V')';
    
    % Asignamos etiquetas a los patrones detectados
    pred = AsignacionAutomatica(tipo_QRS, gt);
    
    % Guardamos para el análisis global
    all_GT = [all_GT; gt(:)]; 
    all_pred = [all_pred; pred(:)];
    
    % Cálculo de métricas manual para evitar errores de classperf con una sola clase
    n_total(i) = length(gt);
    n_V(i) = sum(gt == 1);
    n_N(i) = sum(gt == 0);
    
    tp = sum(gt == 1 & pred == 1);
    tn = sum(gt == 0 & pred == 0);
    fp = sum(gt == 0 & pred == 1);
    fn = sum(gt == 1 & pred == 0);
    
    n_correctos(i) = tp + tn;
    n_fp(i) = fp;
    n_fn(i) = fn;
    
    % Sensibilidad: TP / (TP + FN)
    if (tp + fn) > 0
        sens(i) = (tp / (tp + fn)) * 100;
    else
        sens(i) = 100; % Si no hay Vs, la sensibilidad es "perfecta" por defecto o N/A
    end
    
    % Especificidad: TN / (TN + FP)
    if (tn + fp) > 0
        espec(i) = (tn / (tn + fp)) * 100;
    else
        espec(i) = 100;
    end
end

% Creamos la tabla de resultados detallada
T = table(records', n_total, n_V, n_N, n_correctos, n_fp, n_fn, sens, espec, ...
    'VariableNames', {'Registro', 'Total', 'V', 'N', 'Correctos', 'FP', 'FN', 'Se_pct', 'Sp_pct'});

% Mostramos la tabla por pantalla
disp('--- RESULTADOS POR REGISTRO ---');
disp(T);

% Métricas Agregadas (Globales)
cp_global = classperf(all_GT, logical(all_pred), 'Positive', 1, 'Negative', 0);
fprintf('\n--- RESULTADOS AGREGADOS (TOTAL) ---\n');
fprintf('Registros procesados: %d\n', n_records);
fprintf('Total latidos: %d\n', cp_global.NumberOfObservations);
fprintf('Sensibilidad Global: %.2f%%\n', cp_global.Sensitivity * 100);
fprintf('Especificidad Global: %.2f%%\n', cp_global.Specificity * 100);

% Guardamos métricas globales en un struct para el retorno
statsGlobal.Correctos = cp_global.CorrectRate * cp_global.NumberOfObservations;
statsGlobal.FP = sum(all_GT == 0 & all_pred == 1);
statsGlobal.FN = sum(all_GT == 1 & all_pred == 0);
statsGlobal.Sensibilidad = cp_global.Sensitivity * 100;
statsGlobal.Especificidad = cp_global.Specificity * 100;

% Visualización de matriz de confusión global
figure;
gt_cat = categorical(all_GT, [0 1], {'Normal/Otro', 'Ventricular'});
pred_cat = categorical(all_pred, [0 1], {'Normal/Otro', 'Ventricular'});

% Construir título dinámico basado en los parámetros
if corregir, s_corr = 'Sí'; else, s_corr = 'No'; end
if filtrar, s_filt = 'Sí'; else, s_filt = 'No'; end
titulo_final = sprintf('Matriz de Confusión Global\nMétodo: %s | Ruido: \\pm%d | Corregir: %s | Filtrar: %s', metodo, ruido, s_corr, s_filt);

confusionchart(gt_cat, pred_cat, 'Title', titulo_final, 'FontSize', 20);

end