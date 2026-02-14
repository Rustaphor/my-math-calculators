classdef (Abstract) CFerriteChoke
    %CFerriteChoke Класс ферритовой катушки

    properties (Constant = true)
        MU0 = 4*pi*1E-7;           % Константа: магнитная постоянная (вакуума) [Гн/м]
        Ro_Cu = 1.75E-2;            % Удельное сопротивление меди [Ом·мм²/м]
    end

    properties
        % Входные параметры дросселя
        L (1,1) double {mustBeReal}        % Индуктивность [мкГн]
        Lrev (1,1) double {mustBeBetween(Lrev,1,90)} = 20   % Допустимое относительное отклонения индуктивности от L в [%]
        % Lmin_percent (1,1) double {mustBeBetween(Lmin_percent,20,100)} = 40 % Минимально допустимое значение индуктивности в процентах
        I_rms (1,1) double {mustBeReal}     % Средний RMS ток [A]
        I_peak (1,1) double {mustBeReal}    % Амплитудное (максимальное) значение тока (модуль) [A]
        N_fitPercent (1,1) double {mustBeGreaterThanOrEqual(N_fitPercent,0.15), mustBeLessThanOrEqual(N_fitPercent,0.2)} = 0.15

        % Параметры ферритового материала
        mui (1,1) double {mustBeNonnegative}      % Начальная магнитная проницаемость µi (замкнутого магнитопровода)
        mum (1,1) double {mustBeNonnegative} = 0  % (опционально) Значение магнитной проницаемости µa@Bmax
        Bsat (1,1) double {mustBeReal}      % Индукция насыщения [мТл]
        Bmax (1,1) double {mustBeNonnegative} = 200 % Максимальная рабочая индукция сердечника [мТл]
        Br (1,1) double {mustBeNonnegative} = 0    % Остаточная (remanence) индукция [мТл], актуально для однополярных режимов
        Hc (1,1) double {mustBeNonnegative} = 0    % Напряженность коэрцитивного поля [А/м], ктуально для однополярных режимов

        % Параметры обмотки
        I_density (1,1) double {mustBeReal}  % максимальное значение плотности тока в проводнике [А/мм^2]

        Ae (1,1) double {mustBeReal}         % Площадь поперечного сечения сердечника магнитопровода (effective cross-sectional area) [мм^2]
        le (1,1) double {mustBeReal}         % Средняя длинна магнитного пути сердечника (effective magnetic path length) [мм]
        lgap (1,1) double {mustBeBetween(lgap,0,3.5)} = 0   % Длинна немагнитного зазора [мм], неактуально некоторым типам сердечников (торы)
        Pv (1,1) double {mustBeReal} = 1     % Мощность потерь магнитопровода на единицу объема [кВт/м³]
        Ve (1,1) double {mustBeReal} = 1     % Эффективный объем магнитопровода [мм³]
    end

    properties (Dependent)
        Al (1,1) double {mustBeNonnegative}  % Индуктивность единичного витка без зазора (коэффициент начальной индуктивности) [нГн]
        mue (1,1) double {mustBeGreaterThanOrEqual(mue,1)} % Эффективная магнитная проницаемость с немагнитным зазором
    end

    properties (Abstract)
        K0 (1,1) double {mustBePositive}     % Rоэффициент заполнения окна магнитопровода выбирается (зависит от типа магнитопровода)
        An (1,1) double {mustBePositive}     % Площадь окна для обмотки (с учетом каркаса, если он есть)
        Kwl (1,1) double {mustBeBetween(Kwl,1,99)}          % Укладочный коэффициент намотки в %
        coil_height (1,1) double {mustBeNonnegative}        % Длинна каркаса намотки d [мм]
    end

    properties (Access = private)
        Al_nogapped (1,1) double = 0
    end

    methods (Abstract)
        wavg_len = windingAverageLength(obj, diameter, bobbin_width)
    end

    methods

        function L = L_gapped(obj)
            % Расчет индуктивности катушки с зазором
            L = obj.MU0 * obj.mue * obj.Ae * obj.L / (obj.Al * obj.le);
        end

        function s = CuWireArea(obj)
            % Расчет сечения медного обмоточного провода
            
            arguments (Output)
                s (1,1) double {mustBePositive}     % максимальное значение индукции в магнитопроводе
            end

            s = obj.I_rms / obj.I_density;
        end

        function d = windingCuDiameter(obj)
            % Расчет сечения медного обмоточного провода
            
            arguments (Output)
                d (1,1) double {mustBePositive}     % максимальное значение индукции в магнитопроводе
            end

            d = sqrt(4 * obj.CuWireArea / pi);
        end

        function AcwAe = powerArea(obj,B_max)
            % Вычисление габаритной мощности

            arguments (Input)
                obj
                B_max (1,1) double {mustBePositive} = obj.Bsat    % максимальное значение индукции в магнитопровод
            end

            assert(B_max <= obj.Bsat);

            AcwAe = obj.I_peak * obj.I_rms * obj.L / (obj.K0 * B_max * obj.I_density);
        end


        function NI = AmperePerTurn(obj,mue)
            % Расчет ампер-витков магнитопровода
            arguments (Input)
                obj
                mue (1,1) double {mustBePositive} = obj.mue_max    % максимальное значение индукции в магнитопроводе
            end

            arguments (Output)
                NI (1,1) double {mustBePositive}
            end

            NI = obj.Bmax * (obj.le + obj.lgap) / (obj.MU0 * mue) * 1E-6;   % 1E+6 конвенртация в [А·N]
        end

        function N = windingTurns(obj)
            arguments (Output)
                N (1,1) double {mustBePositive}
            end

            % N = sqrt(obj.L * obj.le / (obj.MU0 * obj.mui * obj.Ae));
            N = ceil(sqrt(obj.L / obj.Al * 1E+3));  % 1E+3 перевод мкГн/нГн в Гн
        end

        function Nmin = windingFitMin(obj, Bmax)
            % Расчет минимального числа витков выбранного магнитопроода,
            % при максимальной магнитной индукции
            arguments (Input)
                obj
                Bmax (1,1) double {mustBePositive} = obj.Bsat    % максимальное значение индукции в магнитопроводе
            end

            arguments (Output)
                Nmin (1,1) double {mustBePositive}
            end

            assert(Bmax <= obj.Bsat);

            warning("Формула вычислает нереально высокие значения!");
            Nmin = obj.L * obj.I_peak / (Bmax * obj.Ae * 1E+3);
        end

        function Nmax = windingFitMax(obj)
            % Расчет максимального количества витков, которые можно
            % уместить в прощади окна обмотки
            arguments (Output)
                 Nmax (1,1) double {mustBePositive}
            end
            warning("Функция не работает, результат нереальный");
            Nmax = ceil(obj.I_density * obj.K0 * obj.An / obj.I_rms * 1E6);
        end

        function result = checkFitCoilTurns(obj, Bmax)
            arguments (Input)
                obj
                Bmax (1,1) double {mustBePositive} = obj.Bsat    % максимальное значение индукции в магнитопроводе
            end

            result = obj.windingFitMin(Bmax) * obj.N_fitPercent <= obj.windingFitMax;
        end

        function cf_gap = Fc_gap(~)
            % @MustBeOverride
            % Вычисление корректирующего фактора для конкретного типа
            % сердечника

            cf_gap = 0;
        end


        function [result, message] = checkFcorrectionGap(obj, lgap)
            % Проверка эффективности выбранного немагнитного зазора lgap

            arguments (Input)
                obj 
                lgap (1,1) double {mustBeNonnegative} = obj.lgap;
            end

            Fcgap = obj.Fc_gap(lgap);
            result = false;

            if (Fcgap > 2)
                message = 'increase_core_area';
                return;
            end
            result = Fcgap <= 1 + obj.Lrev / 100;
        end

        function wl = windingOneLayerLength(obj,diameter,N)
            arguments (Input)
                obj
                diameter (1,1) double {mustBeGreaterThan(diameter,0.01)}
                N (1,1) double {mustBeGreaterThan(N,0)} = obj.windingTurns
            end

            % wl = diameter * N *(1 +Kwl/100);
            wl = diameter * N;
        end

        function wThickness = windingThickness(obj,diameter)
            % Вычисление толщины обмотки при намотки виток к витку

            arguments (Input)
                obj 
                diameter (1,1) double {mustBeGreaterThan(diameter,0.01)}
            end

            k = obj.Kwl / 100;
            wThickness = diameter * ceil(obj.windingOneLayerLength(diameter)/obj.coil_height) / k;
        end

        function wParam = windingSummary(obj,diameter,Kwl,bobbin_length,N)
            arguments (Input)
                obj
                diameter (1,1) double {mustBeGreaterThan(diameter,0.01)}
                Kwl (1,1) double {mustBeBetween(Kwl,1,99)} = obj.Kwl
                bobbin_length (1,1) double {mustBeGreaterThan(bobbin_length,1)} = obj.coil_height
                N (1,1) double {mustBeGreaterThan(N,0)} = obj.windingTurns
            end


            oll = obj.windingOneLayerLength(diameter,N);
            wParam = dictionary;
            wParam('wireOuterDiameter') = diameter;
            wParam('BobbinLength') = bobbin_length;
            wParam('nTurns') = N;
            wParam('TotalLayersCount') = ceil(oll / bobbin_length);
            wParam('nTurnsPerLayer') = floor(bobbin_length/diameter);
            lastLayerTurns = mod(N, wParam('nTurnsPerLayer') * (wParam('TotalLayersCount') - 1));
            if lastLayerTurns == N; lastLayerTurns = 0; end
            wParam('nTurnsLastLayer') = lastLayerTurns;
            wParam('Thickness') = obj.windingThickness(diameter);
        end


        function Al = get.Al(obj)
            if (obj.Al_nogapped == 0)
                % Формула вычисления индуктивности единичного витка (без зазора) [нГн],
                % если таково не задано явно из справочника
                Al = obj.MU0 * obj.mue * obj.Ae / obj.le * 1E+6;
            else
                Al = obj.Al_nogapped * obj.mue / obj.mui;
                % Al = obj.Al_nogapped;
            end
        end 

        function obj = set.Al(obj,val)
            obj.Al_nogapped = val;
        end

        function obj = set.Bmax(obj,val)
            assert (val <= obj.Bsat,"Максимальная индукция не может быть больше индукции насышения!");
            obj.Bmax = val;
        end

        function Bmax = get.Bmax(obj)
            Bmax = obj.Bmax - obj.Br;
        end

        function mue = get.mue(obj)
            mue = 1 / (1/obj.mui + obj.lgap/(obj.le));
            if (isnan(mue)), mue = obj.mui; end
        end

        function obj = set.mue(obj, val)
            arguments (Input)
                obj
                val (1,1) double {mustBePositive}
            end

            if obj.mum > 0
                mu = obj.mum;
            else
                mu = obj.mui;
            end

            % obj.lgap = obj.le / (1/(1/val - 1/obj.mui) - 1);
            obj.lgap = round(obj.le / (mu * val/(mu - val)), 3);
        end

        function Br = get.Br(obj)
            if (obj.Br == 0)
                Br = obj.MU0 * obj.mue * obj.Hc * 1E3; % TODO: Неправильно считает. тут должно быть mua из графика
            else
                Br = obj.Br * obj.mue/obj.mui;
            end
        end

    end

    methods (Access = private)
        function mue = mue_max(obj)
            arguments (Input)
                obj
            end

            if obj.mum > 0
                mu = obj.mum;
            else
                mu = obj.mui;
            end

            mue = 1 / (1/mu + obj.lgap/(obj.le));

            if (isnan(mue)), mue = obj.mui; end
        end
    end
end