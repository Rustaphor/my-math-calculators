classdef CTorroidChoke < CFerriteChoke
    %CTorroidChoke Класс расчета тороидального сердечника
    %   Допустимый диапазон значений коэффициента заполнения обмотки K0 для кольцевого магнитопровода взят из источника:
    %   Гейтенко Е.Н. Источники вторичного электропитания. Схемотехника и расчет. Учебное пособие. — М.: СОЛОН-ПРЕСС, 2008. — 448 с. - 57 стр. 

    properties (Constant)

        % Допустимый диапазон значений коэффициента заполнения обмотки K0 для кольцевого магнитопровода взят из источника:
        % Гейтенко Е.Н. Источники вторичного электропитания. Схемотехника и расчет. Учебное пособие. — М.: СОЛОН-ПРЕСС, 2008. — 448 с. - 57 стр. 
        K0_min = 0.2      % Минимальный коэффициент заполнения витками
        K0_max = 0.5      % Максимальный коэффициент заполнения витками
    end

    properties
        K0 = 0.35
        Kwl = 99
        coil_height = 1
        OD (1,1) double {mustBePositive} = 5    % Внешний диаметр кольцевого сердечника [мм]
        ID (1,1) double {mustBePositive} = 3    % Внутренний диаметр кольцевого сердечника [мм]
        HT (1,1) double {mustBePositive} = 2    % Высота (ширина) кольцевого сердечника [мм] (при соединении колец, указать суммарную ширину)
    end

    properties (Dependent)
        An
    end

    properties (Hidden,SetAccess = private)
        An_cached = 0
    end

    methods

        function obj = CTorroidChoke(opts)
            %CTorroidChoke Construct an instance of this class
            arguments
                opts.?CFerriteChoke
            end

            obj.K0 = obj.K0_min + (obj.K0_max - obj.K0_max / 2);

            for prop = string(fieldnames(opts))'
                obj.(prop) = opts.(prop);
            end
        end

        function obj = set.K0(obj,val)
            mustBeLessThanOrEqual(val,obj.K0_max);
            mustBeGreaterThanOrEqual(val,obj.K0_min)
            obj.K0 = val;
        end

        function An = get.An(obj)
            if (obj.An_cached == 0)
                % Формула вычисления площади свободного окна для намотки торроидального сердечника,
                % если таково не задано явно из справочника
                An = pi * obj.ID ^ 2 / 2;
            else
                An = obj.An_cached;
            end
        end

        function wavg_len = windingAverageLength(obj, diameter, bobbin_width)
            arguments
                obj 
                diameter 
                bobbin_width 
            end

            wavg_len = 100;
        end

        function obj = set.An(obj,val)
            obj.An_cached = val;
        end

    end
end