function [indices_prematuros, RR, RR_mediana] = DetectaPrematurosRritmico(ECG, ventana_mediana, umbral_prematuridad, usar_morfologia, v_ant, v_pos)
% DetectaPrematurosRritmico: Detecta contracciones prematuras basándose en el ritmo (RR)
% y, opcionalmente, morfología para excluir las de origen ventricular ('V').
%
% Entradas:
%   ECG: Estructura que contiene al menos ECG.R (posiciones de ondas R)
%   ventana_mediana: Número de latidos previos para calcular el ritmo base (def: 10)
%   umbral_prematuridad: Factor de reducción del RR para considerar prematuridad (def: 0.8)
%   usar_morfologia: Booleano para activar/desactivar el filtro morfológico (def: true)
%   v_ant: Ventana anterior para extracción de QRS en ms (def: 80)
%   v_pos: Ventana posterior para extracción de QRS en ms (def: 80)
%
% Salidas:
%   indices_prematuros: Índices de ECG.R que corresponden a latidos prematuros
%   RR: Vector de intervalos RR calculados
%   RR_mediana: Vector de medianas móviles usadas como referencia

if nargin < 2 || isempty(ventana_mediana), ventana_mediana = 10; end
if nargin < 3 || isempty(umbral_prematuridad), umbral_prematuridad = 0.8; end
if nargin < 4 || isempty(usar_morfologia), usar_morfologia = true; end
if nargin < 5 || isempty(v_ant), v_ant = 80; end
if nargin < 6 || isempty(v_pos), v_pos = 80; end

% 1. Análisis del Ritmo (RR)
RR = diff(ECG.R);
RR_mediana = zeros(size(RR));
for i = 1:length(RR)
    inicio = max(1, i - ventana_mediana);
    fin = max(1, i - 1);
    if i == 1
        RR_mediana(i) = RR(i);
    else
        RR_mediana(i) = median(RR(inicio:fin));
    end
end

% Identificar latidos prematuros rítmicamente (máscara sobre ECG.R)
es_prematuro_ritmo = false(size(ECG.R));
es_prematuro_ritmo(2:end) = RR < (umbral_prematuridad * RR_mediana);

% 2. Análisis Morfológico (Opcional)
if usar_morfologia
    % Extraemos los latidos
    [latidos, valid_indices] = enventanaQRS(ECG, v_ant, v_pos);

    % Clasificamos por morfología
    [tipo_QRS, ~, num_complejos] = ClasificaComplejos(latidos);

    % Suponemos que el cluster más frecuente es el de morfología normal ('N' o 'A')
    [~, cluster_normal] = max(num_complejos);

    % Creamos una máscara de morfología normal
    es_normal_morfologico = false(size(ECG.R));
    es_normal_morfologico(valid_indices) = (tipo_QRS == cluster_normal);
    
    % Combinación: Prematuro rítmico Y Morfológicamente Normal
    indices_prematuros = find(es_prematuro_ritmo & es_normal_morfologico);
else
    % Solo criterio rítmico
    indices_prematuros = find(es_prematuro_ritmo);
end

end
