# -*- coding: utf-8 -*-
"""
Genera lib/core/data/food_catalog.dart con el catálogo de alimentos
y la base de recetas de KAIZEN.

  python generar_recetas.py
"""
import io

# ==========================================================
#  ALIMENTOS
#  id, nombre, categoria, kcal, prot, carb, gras,
#  precio, formato, gramosFormato, racion
# ==========================================================
ALIMENTOS = [
    # ---------------- PROTEÍNA ----------------
    ('pechuga_pollo','Pechuga de pollo','Proteína',165,31,0,3.6,6.50,'1 kg',1000,150),
    ('muslo_pollo','Muslo de pollo','Proteína',209,26,0,11,4.90,'1 kg',1000,150),
    ('pavo','Filete de pavo','Proteína',135,29,0,1.9,7.20,'1 kg',1000,150),
    ('ternera_magra','Ternera magra','Proteína',190,27,0,9,12.90,'1 kg',1000,150),
    ('lomo_cerdo','Lomo de cerdo','Proteína',172,27,0,7,6.90,'1 kg',1000,150),
    ('carne_picada','Carne picada mixta','Proteína',215,20,0,15,7.50,'1 kg',1000,150),
    ('salmon','Salmón fresco','Proteína',208,20,0,13,14.50,'1 kg',1000,130),
    ('merluza','Merluza','Proteína',89,18,0,1.8,9.90,'1 kg',1000,150),
    ('bacalao','Bacalao','Proteína',82,18,0,0.7,11.90,'1 kg',1000,150),
    ('gambas','Gambas peladas','Proteína',99,24,0,0.3,12.50,'1 kg',1000,120),
    ('atun_lata','Atún en lata al natural','Proteína',116,26,0,1,3.20,'pack 3 latas',168,56),
    ('sardinas_lata','Sardinas en lata','Proteína',208,25,0,11.5,2.40,'pack 3 latas',180,60),
    ('huevos','Huevos','Proteína',143,13,0.7,9.5,2.60,'docena',720,60),
    ('claras_huevo','Claras de huevo','Proteína',52,11,0.7,0.2,3.50,'500 g',500,150),
    ('jamon_serrano','Jamón serrano','Proteína',241,31,0.3,12,9.90,'200 g',200,40),
    ('pavo_lonchas','Pechuga de pavo en lonchas','Proteína',104,17,2,3,2.20,'200 g',200,50),
    ('lentejas','Lentejas cocidas','Proteína',116,9,20,0.4,1.10,'bote 400 g',400,200),
    ('garbanzos','Garbanzos cocidos','Proteína',139,8.9,22,2.6,1.10,'bote 400 g',400,200),
    ('alubias','Alubias blancas cocidas','Proteína',127,8.7,22,0.5,1.10,'bote 400 g',400,200),
    ('tofu','Tofu firme','Proteína',144,15,2,8,2.40,'250 g',250,125),

    # ---------------- HIDRATOS ----------------
    ('arroz','Arroz blanco','Hidratos',350,7,78,0.6,1.40,'1 kg',1000,80),
    ('arroz_integral','Arroz integral','Hidratos',355,8,74,2.5,2.10,'1 kg',1000,80),
    ('pasta','Pasta','Hidratos',355,12,71,1.5,1.20,'1 kg',1000,80),
    ('pasta_integral','Pasta integral','Hidratos',348,13,63,2.5,1.90,'1 kg',1000,80),
    ('patata','Patatas','Hidratos',77,2,17,0.1,1.60,'2 kg',2000,250),
    ('boniato','Boniato','Hidratos',86,1.6,20,0.1,2.40,'1 kg',1000,200),
    ('pan_integral','Pan integral','Hidratos',247,9,41,3.4,1.80,'500 g',500,60),
    ('pan_molde','Pan de molde integral','Hidratos',243,9,38,4,1.60,'500 g',500,60),
    ('avena','Copos de avena','Hidratos',389,17,66,7,2.20,'1 kg',1000,60),
    ('quinoa','Quinoa','Hidratos',368,14,64,6,4.50,'500 g',500,70),
    ('cuscus','Cuscús','Hidratos',376,13,72,0.6,2.20,'500 g',500,70),
    ('tortillas_trigo','Tortillas de trigo','Hidratos',295,8,48,7,1.90,'pack 8',320,40),

    # ---------------- VERDURA ----------------
    ('brocoli','Brócoli','Verdura',34,2.8,7,0.4,2.20,'500 g',500,200),
    ('espinacas','Espinacas','Verdura',23,2.9,3.6,0.4,1.90,'400 g',400,150),
    ('tomate','Tomates','Verdura',18,0.9,3.9,0.2,2.10,'1 kg',1000,150),
    ('lechuga','Lechuga','Verdura',15,1.4,2.9,0.2,1.20,'unidad',400,100),
    ('calabacin','Calabacín','Verdura',17,1.2,3.1,0.3,1.70,'1 kg',1000,200),
    ('berenjena','Berenjena','Verdura',25,1,6,0.2,1.90,'1 kg',1000,200),
    ('pimiento','Pimiento','Verdura',31,1,6,0.3,2.40,'1 kg',1000,150),
    ('cebolla','Cebolla','Verdura',40,1.1,9,0.1,1.30,'1 kg',1000,100),
    ('ajo','Ajo','Verdura',149,6.4,33,0.5,1.50,'malla 250 g',250,5),
    ('zanahoria','Zanahorias','Verdura',41,0.9,10,0.2,1.20,'1 kg',1000,100),
    ('champinones','Champiñones','Verdura',22,3.1,3.3,0.3,2.30,'500 g',500,150),
    ('judias_verdes','Judías verdes','Verdura',31,1.8,7,0.1,2.60,'1 kg',1000,200),
    ('coliflor','Coliflor','Verdura',25,1.9,5,0.3,1.90,'unidad',800,200),
    ('guisantes','Guisantes congelados','Verdura',81,5.4,14,0.4,1.80,'1 kg',1000,150),
    ('pepino','Pepino','Verdura',15,0.7,3.6,0.1,1.40,'1 kg',1000,150),
    ('maiz_lata','Maíz dulce en lata','Verdura',86,3.2,19,1.2,1.20,'bote 300 g',300,80),

    # ---------------- FRUTA ----------------
    ('platano','Plátanos','Fruta',89,1.1,23,0.3,1.95,'1 kg',1000,120),
    ('manzana','Manzanas','Fruta',52,0.3,14,0.2,2.20,'1 kg',1000,180),
    ('naranja','Naranjas','Fruta',47,0.9,12,0.1,1.70,'2 kg',2000,200),
    ('fresas','Fresas','Fruta',32,0.7,7.7,0.3,3.20,'500 g',500,150),
    ('arandanos','Arándanos','Fruta',57,0.7,14,0.3,2.80,'250 g',250,80),
    ('limon','Limones','Fruta',29,1.1,9,0.3,1.80,'1 kg',1000,20),
    ('pera','Peras','Fruta',57,0.4,15,0.1,2.10,'1 kg',1000,170),

    # ---------------- LÁCTEOS ----------------
    ('leche','Leche semidesnatada','Lácteos',46,3.2,4.8,1.6,0.95,'1 L',1000,250),
    ('yogur_natural','Yogur natural','Lácteos',61,3.5,4.7,3.3,1.60,'pack 4',500,125),
    ('yogur_griego','Yogur griego 0%','Lácteos',59,10,3.6,0.4,2.40,'pack 4',600,150),
    ('queso_fresco','Queso fresco batido','Lácteos',72,8,4,2.5,1.85,'500 g',500,200),
    ('queso_curado','Queso curado','Lácteos',389,25,1.4,32,8.90,'500 g',500,30),
    ('mozzarella','Mozzarella','Lácteos',280,22,2.2,20,2.30,'250 g',250,60),
    ('requeson','Requesón','Lácteos',98,11,3.4,4.3,2.10,'250 g',250,100),

    # ---------------- GRASAS ----------------
    ('aceite_oliva','Aceite de oliva virgen','Grasas',884,0,0,100,8.50,'1 L',1000,10),
    ('aguacate','Aguacate','Grasas',160,2,9,15,1.60,'unidad',200,100),
    ('almendras','Almendras','Grasas',579,21,22,50,5.90,'500 g',500,30),
    ('nueces','Nueces','Grasas',654,15,14,65,5.20,'400 g',400,30),
    ('crema_cacahuete','Crema de cacahuete','Grasas',588,25,20,50,3.90,'350 g',350,20),
    ('aceitunas','Aceitunas','Grasas',145,1,3.8,15,1.70,'350 g',350,30),

    # ---------------- DESPENSA ----------------
    ('tomate_triturado','Tomate triturado','Despensa',32,1.3,6,0.3,1.10,'bote 400 g',400,100),
    ('proteina_polvo','Proteína en polvo','Despensa',380,78,6,5,24.90,'1 kg',1000,30),
    ('miel','Miel','Despensa',304,0.3,82,0,4.50,'500 g',500,20),
    ('chocolate_negro','Chocolate negro 85%','Despensa',592,10,20,50,2.10,'100 g',100,20),
    ('cacao_polvo','Cacao puro en polvo','Despensa',228,20,58,11,3.20,'250 g',250,10),
    ('canela','Canela molida','Despensa',247,4,81,1.2,1.50,'50 g',50,2),
    ('pimenton','Pimentón','Despensa',282,14,54,13,1.60,'75 g',75,3),
    ('caldo_verduras','Caldo de verduras','Despensa',9,0.5,1.2,0.2,1.20,'1 L',1000,250),
]

# ==========================================================
#  RECETAS
#  id, nombre, momento, minutos, etiquetas, ingredientes, pasos
# ==========================================================
R = []
def receta(rid, nombre, momento, minutos, etiquetas, ingredientes, pasos,
           raciones=1):
    etiquetas = [e for e in etiquetas if e != 'economico']
    R.append((rid, nombre, momento, minutos, etiquetas, ingredientes, pasos,
              raciones))

# ---------------------- DESAYUNOS ----------------------
receta('des_avena_platano','Avena con plátano y crema de cacahuete','desayuno',8,
 ['vegetariano','rapido'],
 [('avena',60),('leche',250),('platano',120),('crema_cacahuete',20)],
 ['Calienta la leche con la avena a fuego medio, 5 minutos.',
  'Remueve hasta que espese.',
  'Sirve con el plátano en rodajas y la crema de cacahuete por encima.'])

receta('des_tostada_aguacate','Tostada de aguacate y huevo','desayuno',10,
 ['vegetariano','rapido'],
 [('pan_integral',60),('aguacate',100),('huevos',120),('aceite_oliva',5)],
 ['Tuesta el pan.',
  'Machaca el aguacate con sal y extiéndelo sobre el pan.',
  'Haz los huevos a la plancha y colócalos encima.'])

receta('des_yogur_frutos','Yogur griego con arándanos y almendras','desayuno',3,
 ['vegetariano','rapido','alto_proteina'],
 [('yogur_griego',150),('arandanos',80),('almendras',25),('miel',15)],
 ['Pon el yogur en un bol.',
  'Añade los arándanos y las almendras picadas.',
  'Termina con un hilo de miel.'])

receta('des_tortilla_claras','Tortilla de claras con pavo','desayuno',10,
 ['alto_proteina','rapido'],
 [('claras_huevo',200),('huevos',60),('pavo_lonchas',50),('aceite_oliva',5)],
 ['Bate las claras con el huevo entero y una pizca de sal.',
  'Calienta la sartén con el aceite.',
  'Añade el pavo troceado y cuaja la tortilla 2 minutos por lado.'])

receta('des_porridge_cacao','Porridge de cacao y proteína','desayuno',8,
 ['vegetariano','alto_proteina'],
 [('avena',60),('leche',250),('cacao_polvo',10),('proteina_polvo',30),('platano',100)],
 ['Cuece la avena con la leche 5 minutos.',
  'Retira del fuego y deja templar un minuto.',
  'Añade el cacao y la proteína removiendo bien.',
  'Sirve con el plátano en rodajas.'])

receta('des_tostada_tomate','Tostada de tomate y jamón','desayuno',6,
 ['rapido','economico'],
 [('pan_integral',60),('tomate',80),('jamon_serrano',40),('aceite_oliva',8)],
 ['Tuesta el pan.',
  'Ralla el tomate y extiéndelo sobre la tostada.',
  'Añade un hilo de aceite y una pizca de sal.',
  'Coloca el jamón por encima.'])

receta('des_requeson_fresas','Requesón con fresas y nueces','desayuno',4,
 ['vegetariano','rapido','alto_proteina'],
 [('requeson',150),('fresas',120),('nueces',20),('miel',10)],
 ['Pon el requesón en un bol.',
  'Corta las fresas en cuartos y añádelas.',
  'Termina con las nueces troceadas y la miel.'])

receta('des_batido_avena','Batido de avena y fresas','desayuno',3,
 ['vegetariano','rapido','alto_proteina'],
 [('leche',300),('avena',40),('fresas',150),('proteina_polvo',30)],
 ['Mete todo en la batidora.',
  'Bate 40 segundos hasta que quede fino.',
  'Sirve muy frío.'])

receta('des_huevos_revueltos','Huevos revueltos con champiñones','desayuno',10,
 ['vegetariano','alto_proteina'],
 [('huevos',180),('champinones',120),('aceite_oliva',8),('pan_integral',60)],
 ['Saltea los champiñones laminados 5 minutos.',
  'Bate los huevos y échalos en la sartén.',
  'Remueve a fuego bajo hasta que cuajen sin secarse.',
  'Sirve con el pan tostado.'])

receta('des_tostada_crema','Tostada de crema de cacahuete y plátano','desayuno',5,
 ['vegetariano','rapido'],
 [('pan_molde',60),('crema_cacahuete',25),('platano',120),('canela',2)],
 ['Tuesta el pan de molde.',
  'Extiende la crema de cacahuete.',
  'Coloca el plátano en rodajas y espolvorea la canela.'])

receta('des_yogur_avena','Avena remojada de la noche anterior','desayuno',5,
 ['vegetariano','rapido'],
 [('avena',60),('yogur_natural',125),('leche',100),('arandanos',80),('miel',10)],
 ['Mezcla la avena con el yogur y la leche en un bote.',
  'Añade los arándanos y la miel.',
  'Déjalo en la nevera toda la noche.'])

receta('des_pan_aguacate_salmon','Tostada de salmón y aguacate','desayuno',8,
 ['rapido','alto_proteina'],
 [('pan_integral',60),('aguacate',80),('salmon',60),('limon',10)],
 ['Tuesta el pan y extiende el aguacate machacado.',
  'Coloca el salmón por encima.',
  'Termina con unas gotas de limón y pimienta.'])

receta('des_tortitas_avena','Tortitas de avena y plátano','desayuno',15,
 ['vegetariano','alto_proteina'],
 [('avena',60),('huevos',120),('platano',120),('leche',60),('aceite_oliva',5)],
 ['Tritura la avena con el plátano, los huevos y la leche.',
  'Calienta la sartén con unas gotas de aceite.',
  'Vierte porciones pequeñas y dora 2 minutos por lado.'])

receta('des_bol_queso_fruta','Bol de queso batido y fruta','desayuno',4,
 ['vegetariano','rapido','alto_proteina','economico'],
 [('queso_fresco',200),('manzana',150),('almendras',20),('canela',2)],
 ['Pon el queso batido en un bol.',
  'Corta la manzana en dados y añádela.',
  'Termina con las almendras y la canela.'])

receta('des_sandwich_pavo','Sándwich de pavo y queso','desayuno',6,
 ['rapido','economico'],
 [('pan_molde',80),('pavo_lonchas',60),('queso_curado',30),('tomate',60)],
 ['Tuesta el pan de molde.',
  'Monta el sándwich con el pavo, el queso y el tomate en rodajas.',
  'Prensa un minuto en la sartén si lo quieres caliente.'])

receta('des_zumo_naranja_huevos','Huevos cocidos con naranja','desayuno',12,
 ['rapido','economico','alto_proteina'],
 [('huevos',120),('naranja',200),('pan_integral',40)],
 ['Cuece los huevos 9 minutos en agua hirviendo.',
  'Pásalos por agua fría y pélalos.',
  'Sirve con la naranja en gajos y el pan tostado.'])

# ---------------------- COMIDAS ----------------------
receta('com_pollo_arroz','Pollo con arroz y brócoli','comida',25,
 ['alto_proteina','economico'],
 [('pechuga_pollo',150),('arroz',80),('brocoli',200),('aceite_oliva',10)],
 ['Cuece el arroz 15 minutos en agua con sal.',
  'Cuece el brócoli al vapor 8 minutos.',
  'Haz el pollo a la plancha con aceite, sal y pimienta.',
  'Sirve todo junto.'])

receta('com_lentejas','Lentejas con verduras','comida',30,
 ['vegetariano','economico'],
 [('lentejas',200),('zanahoria',100),('cebolla',80),('tomate_triturado',100),('aceite_oliva',10)],
 ['Pocha la cebolla y la zanahoria en aceite, 8 minutos.',
  'Añade el tomate triturado y cocina 5 minutos más.',
  'Incorpora las lentejas escurridas y un vaso de agua.',
  'Cocina 10 minutos a fuego bajo.'])

receta('com_pasta_atun','Pasta con atún y tomate','comida',20,
 ['rapido','economico'],
 [('pasta',90),('atun_lata',112),('tomate_triturado',150),('cebolla',60),('aceite_oliva',10)],
 ['Cuece la pasta según el paquete.',
  'Sofríe la cebolla, añade el tomate y cocina 10 minutos.',
  'Incorpora el atún escurrido.',
  'Mezcla con la pasta.'])

receta('com_ternera_patata','Ternera con patatas al horno','comida',40,
 ['alto_proteina'],
 [('ternera_magra',150),('patata',250),('pimiento',100),('aceite_oliva',15)],
 ['Corta las patatas y el pimiento, aliña con aceite y sal.',
  'Hornea a 200 °C durante 30 minutos.',
  'Marca la ternera en la sartén 3 minutos por lado.',
  'Sirve la carne sobre las patatas.'])

receta('com_arroz_pollo_verduras','Arroz salteado con pollo y verduras','comida',25,
 ['alto_proteina','economico'],
 [('arroz',80),('pechuga_pollo',150),('guisantes',80),('zanahoria',80),('aceite_oliva',10)],
 ['Cuece el arroz y resérvalo.',
  'Saltea el pollo en dados a fuego fuerte.',
  'Añade la zanahoria en dados y los guisantes.',
  'Incorpora el arroz y saltea todo 3 minutos.'])

receta('com_garbanzos_espinacas','Garbanzos con espinacas','comida',25,
 ['vegetariano','economico'],
 [('garbanzos',200),('espinacas',150),('ajo',10),('pimenton',3),('aceite_oliva',15)],
 ['Dora el ajo laminado en el aceite.',
  'Añade las espinacas y deja que reduzcan.',
  'Incorpora los garbanzos escurridos y el pimentón.',
  'Cocina 8 minutos removiendo.'])

receta('com_salmon_patata','Salmón al horno con patata','comida',35,
 ['alto_proteina'],
 [('salmon',150),('patata',250),('limon',20),('aceite_oliva',12)],
 ['Corta la patata en rodajas finas y colócala en la bandeja.',
  'Hornea 20 minutos a 200 °C.',
  'Pon el salmón encima con limón, aceite y sal.',
  'Hornea 12 minutos más.'])

receta('com_pollo_boniato','Pollo al curry con boniato','comida',30,
 ['alto_proteina'],
 [('pechuga_pollo',150),('boniato',200),('cebolla',80),('leche',100),('aceite_oliva',10)],
 ['Asa el boniato en dados 25 minutos a 200 °C.',
  'Sofríe la cebolla y añade el pollo en dados.',
  'Incorpora la leche y las especias, cocina 8 minutos.',
  'Sirve con el boniato.'])

receta('com_pasta_bolonesa','Pasta boloñesa casera','comida',30,
 ['alto_proteina','economico'],
 [('pasta',90),('carne_picada',150),('tomate_triturado',200),('cebolla',80),('zanahoria',60),('aceite_oliva',10)],
 ['Pocha la cebolla y la zanahoria picadas.',
  'Añade la carne y dórala rompiéndola con la cuchara.',
  'Incorpora el tomate y cocina 15 minutos a fuego bajo.',
  'Mezcla con la pasta cocida.'])

receta('com_ensalada_quinoa','Ensalada templada de quinoa y pollo','comida',25,
 ['alto_proteina'],
 [('quinoa',70),('pechuga_pollo',150),('tomate',100),('pepino',80),('aceite_oliva',10)],
 ['Cuece la quinoa 15 minutos y escúrrela.',
  'Haz el pollo a la plancha y córtalo en tiras.',
  'Mezcla con el tomate y el pepino en dados.',
  'Aliña con aceite, sal y limón.'])

receta('com_lomo_arroz','Lomo de cerdo con arroz integral','comida',30,
 ['alto_proteina','economico'],
 [('lomo_cerdo',150),('arroz_integral',80),('pimiento',100),('aceite_oliva',10)],
 ['Cuece el arroz integral 25 minutos.',
  'Saltea el pimiento en tiras.',
  'Haz el lomo a la plancha 3 minutos por lado.',
  'Sirve todo junto.'])

receta('com_alubias_verduras','Alubias con verduras','comida',25,
 ['vegetariano','economico'],
 [('alubias',200),('calabacin',150),('tomate',120),('cebolla',60),('aceite_oliva',12)],
 ['Sofríe la cebolla y el calabacín en dados.',
  'Añade el tomate troceado y cocina 8 minutos.',
  'Incorpora las alubias escurridas.',
  'Cocina 8 minutos más a fuego bajo.'])

receta('com_pollo_cuscus','Cuscús con pollo y verduras','comida',20,
 ['rapido','alto_proteina'],
 [('cuscus',70),('pechuga_pollo',150),('calabacin',100),('zanahoria',80),('aceite_oliva',10)],
 ['Hidrata el cuscús con caldo hirviendo, 5 minutos tapado.',
  'Saltea las verduras en dados.',
  'Añade el pollo en tiras y dóralo.',
  'Mezcla todo con el cuscús.'])

receta('com_merluza_patatas','Merluza a la plancha con patatas','comida',30,
 ['economico'],
 [('merluza',180),('patata',250),('ajo',8),('aceite_oliva',12)],
 ['Cuece las patatas en rodajas 15 minutos.',
  'Dora el ajo laminado en aceite.',
  'Haz la merluza a la plancha 4 minutos por lado.',
  'Riega con el aceite de ajo.'])

receta('com_arroz_tres_delicias','Arroz con huevo y guisantes','comida',20,
 ['vegetariano','rapido','economico'],
 [('arroz',80),('huevos',120),('guisantes',80),('zanahoria',60),('aceite_oliva',10)],
 ['Cuece el arroz y resérvalo.',
  'Haz un revuelto con los huevos y sácalo.',
  'Saltea la zanahoria en dados y los guisantes.',
  'Añade el arroz y el huevo, saltea 3 minutos.'])

receta('com_pavo_verduras','Pavo salteado con verduras','comida',20,
 ['rapido','alto_proteina'],
 [('pavo',150),('brocoli',150),('pimiento',100),('ajo',8),('aceite_oliva',10)],
 ['Corta el pavo en tiras y sálalo.',
  'Saltea el ajo y las verduras a fuego fuerte 6 minutos.',
  'Añade el pavo y saltea 5 minutos más.'])

receta('com_pastel_patata','Pastel de patata y carne','comida',45,
 ['alto_proteina'],
 [('patata',300),('carne_picada',150),('cebolla',80),('leche',60),('aceite_oliva',10)],
 ['Cuece las patatas y hazlas puré con la leche.',
  'Sofríe la cebolla y añade la carne.',
  'Monta en una fuente: carne abajo, puré encima.',
  'Gratina 10 minutos a 200 °C.'])

receta('com_bacalao_garbanzos','Bacalao con garbanzos','comida',30,
 ['alto_proteina'],
 [('bacalao',150),('garbanzos',200),('espinacas',100),('ajo',8),('aceite_oliva',12)],
 ['Dora el ajo en el aceite.',
  'Añade las espinacas hasta que reduzcan.',
  'Incorpora los garbanzos y cocina 5 minutos.',
  'Coloca el bacalao encima y tapa 8 minutos.'])

receta('com_pollo_asado_verduras','Pollo asado con verduras al horno','comida',45,
 ['alto_proteina','economico'],
 [('muslo_pollo',180),('patata',200),('cebolla',100),('pimiento',100),('aceite_oliva',15)],
 ['Corta todas las verduras en trozos grandes.',
  'Coloca el pollo encima y aliña con aceite, sal y pimentón.',
  'Hornea 40 minutos a 200 °C dando la vuelta a media cocción.'])

receta('com_espaguetis_gambas','Espaguetis con gambas y ajo','comida',20,
 ['rapido','alto_proteina'],
 [('pasta',90),('gambas',120),('ajo',10),('aceite_oliva',15),('limon',10)],
 ['Cuece la pasta.',
  'Dora el ajo laminado en el aceite sin que se queme.',
  'Añade las gambas y saltea 3 minutos.',
  'Mezcla con la pasta y termina con limón.'])

receta('com_burrito_pollo','Burrito de pollo y alubias','comida',20,
 ['rapido','alto_proteina'],
 [('tortillas_trigo',80),('pechuga_pollo',150),('alubias',100),('tomate',80),('maiz_lata',60)],
 ['Haz el pollo a tiras en la sartén.',
  'Calienta las tortillas 30 segundos por lado.',
  'Rellena con el pollo, las alubias, el tomate y el maíz.',
  'Enrolla apretando bien.'])

receta('com_arroz_lentejas','Arroz con lentejas','comida',25,
 ['vegetariano','economico'],
 [('arroz',70),('lentejas',200),('cebolla',80),('pimenton',3),('aceite_oliva',12)],
 ['Sofríe la cebolla picada hasta que esté transparente.',
  'Añade el pimentón y remueve fuera del fuego.',
  'Incorpora el arroz, las lentejas y agua.',
  'Cocina 18 minutos a fuego medio.'])

receta('com_ensalada_pasta','Ensalada de pasta con atún','comida',18,
 ['rapido','economico'],
 [('pasta',80),('atun_lata',112),('tomate',100),('maiz_lata',60),('aceitunas',30),('aceite_oliva',10)],
 ['Cuece la pasta y enfríala bajo el grifo.',
  'Mezcla con el atún, el tomate en dados, el maíz y las aceitunas.',
  'Aliña con aceite, vinagre y sal.'])

# ---------------------- CENAS ----------------------
receta('cen_salmon_quinoa','Salmón con quinoa y espinacas','cena',25,
 ['alto_proteina'],
 [('salmon',130),('quinoa',70),('espinacas',150),('aceite_oliva',10)],
 ['Cuece la quinoa 15 minutos.',
  'Saltea las espinacas con aceite y ajo.',
  'Haz el salmón a la plancha, 4 minutos por lado.',
  'Emplata todo junto.'])

receta('cen_tortilla_calabacin','Tortilla de calabacín y queso','cena',15,
 ['vegetariano','rapido','alto_proteina'],
 [('huevos',180),('calabacin',200),('queso_curado',30),('aceite_oliva',10)],
 ['Corta el calabacín en rodajas finas y saltéalo 6 minutos.',
  'Bate los huevos con sal y el queso rallado.',
  'Mezcla con el calabacín y cuaja 3 minutos por lado.'])

receta('cen_merluza_verduras','Merluza al horno con verduras','cena',30,
 ['economico'],
 [('merluza',150),('calabacin',150),('tomate',150),('aceite_oliva',10)],
 ['Coloca las verduras en rodajas en una bandeja.',
  'Pon la merluza encima con aceite, sal y limón.',
  'Hornea 18 minutos a 190 °C.'])

receta('cen_ensalada_garbanzos','Ensalada de garbanzos y atún','cena',10,
 ['rapido','economico'],
 [('garbanzos',200),('atun_lata',56),('tomate',150),('cebolla',50),('aceite_oliva',10)],
 ['Escurre los garbanzos y ponlos en un bol.',
  'Añade el tomate y la cebolla picados.',
  'Incorpora el atún y aliña con aceite, vinagre y sal.'])

receta('cen_crema_calabacin','Crema de calabacín con pollo','cena',25,
 ['alto_proteina','economico'],
 [('calabacin',300),('patata',100),('caldo_verduras',300),('pechuga_pollo',120),('aceite_oliva',8)],
 ['Cuece el calabacín y la patata en el caldo 15 minutos.',
  'Tritura hasta que quede fino.',
  'Haz el pollo a la plancha y córtalo en tiras.',
  'Sirve la crema con el pollo por encima.'])

receta('cen_revuelto_gambas','Revuelto de gambas y espárragos','cena',12,
 ['rapido','alto_proteina'],
 [('huevos',180),('gambas',100),('ajo',8),('aceite_oliva',10)],
 ['Dora el ajo en el aceite.',
  'Añade las gambas y saltea 2 minutos.',
  'Echa los huevos batidos y remueve a fuego bajo.'])

receta('cen_pollo_ensalada','Ensalada César ligera de pollo','cena',15,
 ['rapido','alto_proteina'],
 [('lechuga',150),('pechuga_pollo',150),('yogur_griego',60),('queso_curado',20),('pan_integral',30)],
 ['Haz el pollo a la plancha y córtalo en tiras.',
  'Mezcla el yogur con limón, sal y pimienta para la salsa.',
  'Monta la ensalada con la lechuga, el pollo y el pan tostado en dados.',
  'Termina con el queso rallado.'])

receta('cen_berenjena_rellena','Berenjenas rellenas de carne','cena',40,
 ['alto_proteina'],
 [('berenjena',300),('carne_picada',120),('tomate_triturado',100),('cebolla',60),('mozzarella',50)],
 ['Asa las berenjenas partidas por la mitad 20 minutos.',
  'Vacía la pulpa y sofríela con la cebolla y la carne.',
  'Añade el tomate y cocina 8 minutos.',
  'Rellena, cubre con queso y gratina 8 minutos.'])

receta('cen_sopa_verduras','Sopa de verduras con huevo','cena',25,
 ['vegetariano','economico'],
 [('caldo_verduras',400),('zanahoria',100),('judias_verdes',120),('patata',100),('huevos',60)],
 ['Cuece las verduras en dados en el caldo, 18 minutos.',
  'Añade el huevo batido en hilo removiendo.',
  'Rectifica de sal y sirve.'])

receta('cen_tofu_verduras','Tofu salteado con verduras','cena',18,
 ['vegetariano','rapido','alto_proteina'],
 [('tofu',150),('brocoli',150),('pimiento',100),('ajo',8),('aceite_oliva',12)],
 ['Corta el tofu en dados y dóralo bien por todas las caras.',
  'Sácalo y saltea las verduras con el ajo.',
  'Devuelve el tofu y saltea 3 minutos más.'])

receta('cen_pavo_champinones','Pavo con champiñones','cena',20,
 ['rapido','alto_proteina'],
 [('pavo',150),('champinones',200),('ajo',8),('aceite_oliva',10),('leche',50)],
 ['Saltea los champiñones laminados con el ajo.',
  'Añade el pavo en tiras y dóralo.',
  'Incorpora la leche y reduce 3 minutos.'])

receta('cen_coliflor_horno','Coliflor al horno con queso','cena',35,
 ['vegetariano','economico'],
 [('coliflor',300),('queso_curado',40),('aceite_oliva',12),('pimenton',3)],
 ['Corta la coliflor en ramilletes y aliña con aceite y pimentón.',
  'Hornea 25 minutos a 200 °C.',
  'Añade el queso rallado y gratina 6 minutos.'])

receta('cen_sardinas_ensalada','Sardinas con ensalada de tomate','cena',10,
 ['rapido','economico','alto_proteina'],
 [('sardinas_lata',120),('tomate',200),('cebolla',50),('aceite_oliva',10),('pan_integral',40)],
 ['Corta el tomate y la cebolla en rodajas finas.',
  'Aliña con aceite, sal y orégano.',
  'Coloca las sardinas encima y sirve con el pan.'])

receta('cen_wok_pollo','Wok de pollo y judías verdes','cena',20,
 ['rapido','alto_proteina'],
 [('pechuga_pollo',150),('judias_verdes',200),('zanahoria',80),('ajo',8),('aceite_oliva',10)],
 ['Cuece las judías 8 minutos y escúrrelas.',
  'Saltea el ajo y el pollo en tiras a fuego fuerte.',
  'Añade las verduras y saltea 4 minutos.'])

receta('cen_pizza_tortilla','Pizza rápida sobre tortilla','cena',15,
 ['rapido','economico'],
 [('tortillas_trigo',80),('tomate_triturado',80),('mozzarella',60),('pavo_lonchas',50),('champinones',60)],
 ['Extiende el tomate sobre la tortilla.',
  'Reparte el queso, el pavo y los champiñones laminados.',
  'Hornea 10 minutos a 220 °C hasta que el queso funda.'])

receta('cen_huevos_plancha','Huevos a la plancha con pisto','cena',30,
 ['vegetariano','economico'],
 [('huevos',120),('calabacin',150),('pimiento',100),('cebolla',80),('tomate_triturado',150),('aceite_oliva',15)],
 ['Sofríe la cebolla, el pimiento y el calabacín en dados.',
  'Añade el tomate y cocina 15 minutos a fuego bajo.',
  'Haz los huevos a la plancha y sírvelos sobre el pisto.'])

receta('cen_bacalao_pimientos','Bacalao con pimientos','cena',25,
 ['alto_proteina'],
 [('bacalao',160),('pimiento',200),('ajo',10),('aceite_oliva',15)],
 ['Asa los pimientos en tiras a fuego lento 15 minutos.',
  'Dora el ajo laminado aparte.',
  'Haz el bacalao a la plancha 4 minutos por lado.',
  'Sirve con los pimientos y el aceite de ajo.'])

receta('cen_ensalada_completa','Ensalada completa de pavo y aguacate','cena',12,
 ['rapido','alto_proteina'],
 [('lechuga',150),('pavo_lonchas',80),('aguacate',100),('tomate',100),('nueces',20),('aceite_oliva',8)],
 ['Trocea la lechuga y el tomate.',
  'Añade el pavo en tiras y el aguacate en dados.',
  'Termina con las nueces y aliña con aceite y vinagre.'])

receta('cen_crema_zanahoria','Crema de zanahoria con requesón','cena',25,
 ['vegetariano'],
 [('zanahoria',250),('calabacin',150),('caldo_verduras',350),
  ('requeson',100),('nueces',15),('aceite_oliva',10)],
 ['Cuece las verduras en el caldo 18 minutos.',
  'Tritura hasta que quede una crema fina.',
  'Sirve con el requesón en el centro y las nueces picadas.',
  'Termina con un hilo de aceite.'])

receta('cen_lomo_ensalada','Lomo a la plancha con ensalada','cena',15,
 ['rapido','alto_proteina','economico'],
 [('lomo_cerdo',150),('lechuga',120),('tomate',120),('aceitunas',30),('aceite_oliva',10)],
 ['Haz el lomo a la plancha 3 minutos por lado.',
  'Monta la ensalada con la lechuga, el tomate y las aceitunas.',
  'Aliña y sirve con la carne.'])

# ---------------------- SNACKS ----------------------
receta('sna_batido_proteina','Batido post-entreno','snack',3,
 ['rapido','alto_proteina'],
 [('proteina_polvo',30),('leche',250),('platano',120)],
 ['Mete todo en la batidora.','Bate 30 segundos.'])

receta('sna_queso_fresas','Queso batido con fresas y nueces','snack',3,
 ['vegetariano','rapido','alto_proteina'],
 [('queso_fresco',200),('fresas',150),('nueces',25)],
 ['Corta las fresas en cuartos.',
  'Mézclalas con el queso batido y las nueces troceadas.'])

receta('sna_yogur_almendras','Yogur griego con almendras','snack',2,
 ['vegetariano','rapido','alto_proteina'],
 [('yogur_griego',150),('almendras',25),('miel',10)],
 ['Pon el yogur en un bol.','Añade las almendras y la miel.'])

receta('sna_tostada_pavo','Tostada de pavo y queso','snack',5,
 ['rapido','economico'],
 [('pan_integral',40),('pavo_lonchas',50),('queso_curado',20)],
 ['Tuesta el pan.','Coloca el pavo y el queso encima.'])

receta('sna_manzana_crema','Manzana con crema de cacahuete','snack',3,
 ['vegetariano','rapido'],
 [('manzana',180),('crema_cacahuete',20)],
 ['Corta la manzana en gajos.','Unta cada gajo con la crema.'])

receta('sna_huevos_cocidos','Huevos cocidos con sal','snack',12,
 ['rapido','economico','alto_proteina'],
 [('huevos',120)],
 ['Cuece los huevos 9 minutos.',
  'Enfríalos bajo el grifo y pélalos.',
  'Sirve con sal y pimienta.'])

receta('sna_frutos_secos','Puñado de frutos secos','snack',1,
 ['vegetariano','rapido'],
 [('almendras',20),('nueces',15)],
 ['Mezcla los frutos secos en un bol pequeño.'])

receta('sna_requeson_miel','Requesón con miel y canela','snack',3,
 ['vegetariano','rapido','alto_proteina'],
 [('requeson',150),('miel',15),('canela',2)],
 ['Pon el requesón en un bol.',
  'Añade la miel y espolvorea la canela.'])

receta('sna_chocolate_almendras','Chocolate negro con almendras','snack',1,
 ['vegetariano','rapido'],
 [('chocolate_negro',20),('almendras',15)],
 ['Sirve el chocolate troceado con las almendras.'])

receta('sna_batido_cacao','Batido de cacao y proteína','snack',3,
 ['vegetariano','rapido','alto_proteina'],
 [('leche',250),('proteina_polvo',30),('cacao_polvo',10)],
 ['Bate todo junto 30 segundos.','Sirve muy frío.'])

receta('sna_tomate_atun','Tomates rellenos de atún','snack',8,
 ['rapido','economico','alto_proteina'],
 [('tomate',200),('atun_lata',56),('aceite_oliva',8)],
 ['Vacía los tomates con cuidado.',
  'Mezcla el atún con un poco de aceite y sal.',
  'Rellena los tomates.'])

receta('sna_yogur_avena','Yogur con avena y plátano','snack',3,
 ['vegetariano','rapido'],
 [('yogur_natural',125),('avena',30),('platano',100)],
 ['Mezcla el yogur con la avena.',
  'Añade el plátano en rodajas.'])


# ---------------------- CAPRICHOS SANOS ----------------------
receta('dul_muffins_avena','Muffins de avena y plátano','snack',25,
 ['vegetariano','dulce_sano'],
 [('avena',80),('platano',200),('huevos',120),('cacao_polvo',10),('canela',2)],
 ['Tritura el plátano con los huevos hasta que quede una crema.',
  'Añade la avena, el cacao y la canela y mezcla bien.',
  'Reparte en moldes de magdalena sin llenarlos del todo.',
  'Hornea 18 minutos a 180 grados.',
  'Deja enfriar antes de desmoldar.'], raciones=6)

receta('dul_bizcocho_taza','Bizcocho de taza en dos minutos','snack',5,
 ['vegetariano','dulce_sano','rapido','alto_proteina'],
 [('avena',40),('huevos',60),('leche',60),('cacao_polvo',10),('proteina_polvo',20)],
 ['Mezcla todo en una taza grande hasta que no queden grumos.',
  'Mete la taza en el microondas dos minutos a máxima potencia.',
  'Deja reposar un minuto antes de comer, sale muy caliente.'])

receta('dul_tortitas_proteina','Tortitas de proteína','desayuno',15,
 ['vegetariano','dulce_sano','alto_proteina'],
 [('avena',50),('claras_huevo',150),('proteina_polvo',30),('platano',100),('canela',2)],
 ['Tritura todos los ingredientes juntos.',
  'Calienta una sartén antiadherente a fuego medio.',
  'Vierte porciones pequeñas y espera a que salgan burbujas.',
  'Da la vuelta y dora un minuto más.'])

receta('dul_mousse_chocolate','Mousse de chocolate y requesón','snack',5,
 ['vegetariano','dulce_sano','rapido','alto_proteina'],
 [('requeson',200),('cacao_polvo',15),('miel',15),('chocolate_negro',10)],
 ['Bate el requesón con el cacao y la miel hasta que quede cremoso.',
  'Reparte en dos vasos.',
  'Ralla el chocolate negro por encima.',
  'Deja media hora en la nevera.'], raciones=2)

receta('dul_helado_platano','Helado de plátano y cacahuete','snack',5,
 ['vegetariano','dulce_sano','rapido'],
 [('platano',250),('crema_cacahuete',20),('leche',40)],
 ['Congela el plátano en rodajas la noche anterior.',
  'Tritura el plátano congelado con la leche hasta que quede cremoso.',
  'Añade la crema de cacahuete y mezcla con una cuchara.',
  'Come al momento o vuelve a congelar media hora.'])

receta('dul_galletas_avena','Galletas de avena y plátano','snack',20,
 ['vegetariano','dulce_sano'],
 [('avena',100),('platano',200),('almendras',30),('canela',2)],
 ['Machaca el plátano con un tenedor.',
  'Mezcla con la avena y las almendras picadas.',
  'Haz montoncitos aplastados sobre papel de horno.',
  'Hornea 15 minutos a 180 grados.'], raciones=8)

receta('dul_arroz_leche','Arroz con leche ligero','snack',30,
 ['vegetariano','dulce_sano'],
 [('arroz',50),('leche',350),('canela',3),('miel',15),('limon',10)],
 ['Cuece el arroz en la leche a fuego muy bajo, removiendo a menudo.',
  'Añade la piel de limón y la canela en rama si la tienes.',
  'Cocina 25 minutos hasta que espese.',
  'Endulza con la miel fuera del fuego.'])

receta('dul_natillas_proteina','Natillas de proteína y cacao','snack',5,
 ['vegetariano','dulce_sano','rapido','alto_proteina'],
 [('yogur_griego',200),('proteina_polvo',25),('cacao_polvo',10),('arandanos',60)],
 ['Bate el yogur con la proteína y el cacao.',
  'Reparte en un cuenco.',
  'Cubre con los arándanos.'])

receta('dul_manzana_horno','Manzana asada con canela y nueces','snack',30,
 ['vegetariano','dulce_sano','ligera'],
 [('manzana',200),('nueces',20),('canela',3),('miel',10)],
 ['Quita el corazón de la manzana sin partirla.',
  'Rellena el hueco con las nueces picadas y la miel.',
  'Espolvorea la canela por encima.',
  'Hornea 25 minutos a 180 grados.'])

receta('dul_yogur_pera','Yogur con pera y nueces','snack',4,
 ['vegetariano','dulce_sano','rapido','ligera'],
 [('yogur_natural',125),('pera',170),('nueces',15),('canela',2)],
 ['Corta la pera en dados.',
  'Mézclala con el yogur.',
  'Termina con las nueces y la canela.'])


# ==========================================================
#  GENERACIÓN DEL DART
# ==========================================================
def dart_lista(xs):
    return ', '.join("'%s'" % x for x in xs)

def main():
    # 'ligera' se deduce de las calorías: menos de 350 kcal
    kc = {a[0]: a[3] for a in ALIMENTOS}
    for i, (rid, nom, mom, mins, tags, ings, pasos, rac) in enumerate(R):
        kcal = sum(kc[x] * g / 100 for x, g in ings if x in kc) / rac
        if kcal < 350 and 'ligera' not in tags:
            tags = tags + ['ligera']
        R[i] = (rid, nom, mom, mins, tags, ings, pasos, rac)

    out = []
    a = out.append

    a("import '../models/nutrition.dart';")
    a('')
    a('/// Catálogo de alimentos y recetas de KAIZEN.')
    a('///')
    a('/// Cada alimento indica cuántos gramos contiene su envase, para poder')
    a('/// calcular cuántos paquetes hacen falta en la lista de la compra.')
    a('///')
    a('/// GENERADO por generar_recetas.py — no editar a mano.')
    a('class FoodCatalog {')
    a("  static const List<String> categorias = [")
    for c in ['Proteína','Hidratos','Verdura','Fruta','Lácteos','Grasas','Despensa']:
        a("    '%s'," % c)
    a('  ];')
    a('')
    a('  static const List<String> etiquetas = [')
    for e in ['vegetariano','alto_proteina','rapido','ligera','dulce_sano']:
        a("    '%s'," % e)
    a('  ];')
    a('')

    # ---- alimentos ----
    a('  static const List<FoodItem> alimentos = [')
    cat_actual = None
    for (fid,nom,cat,kcal,p,c,g,precio,fmt,gr,rac) in ALIMENTOS:
        if cat != cat_actual:
            a('')
            a('    // ---------------- %s ----------------' % cat.upper())
            cat_actual = cat
        a("    FoodItem(id: '%s', nombre: '%s', categoria: '%s'," % (fid,nom,cat))
        a("        kcal100: %d, proteina100: %s, carbos100: %s, grasa100: %s,"
          % (kcal, p, c, g))
        a("        formato: '%s', gramosFormato: %d, racionG: %d),"
          % (fmt, gr, rac))
    a('  ];')
    a('')

    # ---- helpers ----
    a('''  static FoodItem? porId(String id) {
    for (final f in alimentos) {
      if (f.id == id) return f;
    }
    return null;
  }

  static List<FoodItem> porCategoria(String categoria) =>
      alimentos.where((f) => f.categoria == categoria).toList();

  static List<FoodItem> buscar(String q) {
    final t = q.toLowerCase().trim();
    if (t.isEmpty) return alimentos;
    return alimentos.where((f) => f.nombre.toLowerCase().contains(t)).toList();
  }
''')

    # ---- recetas ----
    a('  static const List<Recipe> recetas = [')
    momento_actual = None
    for (rid,nom,mom,mins,tags,ings,pasos,rac) in R:
        if mom != momento_actual:
            a('')
            a('    // ---------------- %sS ----------------' % mom.upper())
            momento_actual = mom
        a('    Recipe(')
        a("      id: '%s'," % rid)
        a("      nombre: '%s'," % nom.replace("'", "\\'"))
        a("      momento: '%s'," % mom)
        a("      minutos: %d," % mins)
        a("      etiquetas: [%s]," % dart_lista(tags))
        if rac != 1:
            a("      raciones: %d," % rac)
        a('      ingredientes: [')
        for (i,gr) in ings:
            a("        RecipeIngredient('%s', %d)," % (i,gr))
        a('      ],')
        a('      pasos: [')
        for p in pasos:
            a("        '%s'," % p.replace("'", "\\'"))
        a('      ],')
        a('    ),')
    a('  ];')
    a('')

    a('''  static List<Recipe> recetasDe(String momento) =>
      recetas.where((r) => r.momento == momento).toList();

  static Recipe? recetaPorId(String id) {
    for (final r in recetas) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Calorías POR RACIÓN. Los ingredientes son del total, así que
  /// se divide entre las raciones que salen.
  static int kcalReceta(Recipe r) => macrosReceta(r).kcal;

  /// Proteína por ración
  static double proteinaReceta(Recipe r) => macrosReceta(r).proteina;

  /// Macros por ración
  static ({int kcal, double proteina, double carbos, double grasa})
      macrosReceta(Recipe r) {
    var kcal = 0;
    var p = 0.0, c = 0.0, g = 0.0;
    for (final i in r.ingredientes) {
      final f = porId(i.foodId);
      if (f == null) continue;
      kcal += f.kcalPara(i.gramos);
      p += f.proteinaPara(i.gramos);
      c += f.carbosPara(i.gramos);
      g += f.grasaPara(i.gramos);
    }
    final n = r.raciones < 1 ? 1 : r.raciones;
    return (
      kcal: (kcal / n).round(),
      proteina: p / n,
      carbos: c / n,
      grasa: g / n,
    );
  }

  /// Gramos de un ingrediente que corresponden a UNA ración
  static int gramosPorRacion(Recipe r, RecipeIngredient i) {
    final n = r.raciones < 1 ? 1 : r.raciones;
    final g = (i.gramos / n).round();
    return g < 1 ? 1 : g;
  }

  /// Cuánto se necesita de cada alimento para una lista de recetas
  static Map<String, int> ingredientesDe(List<Recipe> recetas) {
    final total = <String, int>{};
    for (final r in recetas) {
      for (final i in r.ingredientes) {
        total[i.foodId] = (total[i.foodId] ?? 0) + i.gramos;
      }
    }
    return total;
  }

  /// Convierte gramos necesarios en líneas de compra,
  /// redondeando al alza al número de envases.
  static List<ShoppingItem> listaDeCompra(Map<String, int> gramosPorAlimento) {
    final lineas = <ShoppingItem>[];
    gramosPorAlimento.forEach((id, gramos) {
      final f = porId(id);
      if (f == null || gramos <= 0) return;
      final n = f.envasesPara(gramos);
      lineas.add(ShoppingItem(
        foodId: f.id,
        nombre: f.nombre,
        formato: f.formato,
        gramosNecesarios: gramos,
        envases: n < 1 ? 1 : n,
      ));
    });
    lineas.sort((a, b) => a.nombre.compareTo(b.nombre));
    return lineas;
  }
}''')

    io.open('lib/core/data/food_catalog.dart','w',encoding='utf-8').write('\n'.join(out)+'\n')

    # ---- informe ----
    ids = {a[0] for a in ALIMENTOS}
    malos = []
    for (rid,nom,mom,mins,tags,ings,pasos,rac) in R:
        for (i,_) in ings:
            if i not in ids:
                malos.append((rid,i))

    print('Alimentos :', len(ALIMENTOS))
    print('Recetas   :', len(R))
    import collections
    print('Por momento:', dict(collections.Counter(r[2] for r in R)))
    print('Por etiqueta:', dict(collections.Counter(t for r in R for t in r[4])))
    print('Ingredientes inexistentes:', malos or 'ninguno')

    kc = {a[0]: a[3] for a in ALIMENTOS}
    kcals = sorted((sum(kc[i]*g/100 for i,g in ings)/rac, nom)
                   for (rid,nom,mom,mins,tags,ings,pasos,rac) in R)
    print('Kcal   min %d (%s)  max %d (%s)' %
          (kcals[0][0], kcals[0][1], kcals[-1][0], kcals[-1][1]))


if __name__ == '__main__':
    main()
