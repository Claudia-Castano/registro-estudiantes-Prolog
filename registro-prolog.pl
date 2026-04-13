:- use_module(library(readutil)).
:- dynamic estudiantes_memoria/1.

archivo('University.txt').

main :-
    cargar_estudiantes(Lista),
    retractall(estudiantes_memoria(_)),
    assertz(estudiantes_memoria(Lista)),
    writeln('============================================='),
    writeln(' SISTEMA DE REGISTRO DE ESTUDIANTES - PROLOG '),
    writeln('============================================='),
    menu_principal.

:- initialization(main).

menu_principal :-
    repeat,
    nl,
    writeln('----------- MENU -----------'),
    writeln('1. Registrar entrada'),
    writeln('2. Registrar salida'),
    writeln('3. Buscar estudiante por ID'),
    writeln('4. Listar estudiantes'),
    writeln('5. Salir'),
    write('Seleccione una opcion: '),
    read_line_to_string(user_input, OpcionStr),
    manejar_opcion(OpcionStr),
    OpcionStr = "5",
    !.

manejar_opcion("1") :-
    registrar_entrada,
    !.
manejar_opcion("2") :-
    registrar_salida,
    !.
manejar_opcion("3") :-
    buscar_estudiante_activo,
    !.
manejar_opcion("4") :-
    listar_estudiantes_desde_archivo,
    !.
manejar_opcion("5") :-
    writeln('Saliendo del programa...'),
    !.
manejar_opcion(_) :-
    writeln('Opcion no valida. Intente nuevamente.').

cargar_estudiantes(Lista) :-
    archivo(Archivo),
    ( exists_file(Archivo) ->
        open(Archivo, read, Stream),
        leer_estudiantes(Stream, Lista),
        close(Stream)
    ;
        Lista = []
    ).

leer_estudiantes(Stream, []) :-
    at_end_of_stream(Stream),
    !.
leer_estudiantes(Stream, [Termino|Resto]) :-
    \+ at_end_of_stream(Stream),
    read(Stream, Termino),
    Termino \== end_of_file,
    !,
    leer_estudiantes(Stream, Resto).
leer_estudiantes(_, []).

guardar_estudiantes(Lista) :-
    archivo(Archivo),
    open(Archivo, write, Stream),
    guardar_lista(Stream, Lista),
    close(Stream).

guardar_lista(_, []).
guardar_lista(Stream, [Estudiante|Resto]) :-
    writeq(Stream, Estudiante),
    write(Stream, '.'),
    nl(Stream),
    guardar_lista(Stream, Resto).

tiempo_actual_epoch(Epoch) :-
    get_time(Epoch).

formatear_hora(Epoch, Texto) :-
    number(Epoch),
    Epoch > 0,
    format_time(atom(Texto), '%Y-%m-%d %H:%M:%S', Epoch),
    !.
formatear_hora(_, 'Sin registro').

formatear_duracion(Segundos, Texto) :-
    Total is round(Segundos),
    Horas is Total // 3600,
    R1 is Total mod 3600,
    Minutos is R1 // 60,
    Segs is R1 mod 60,
    format(atom(Texto), '~|~`0t~d~2+:~|~`0t~d~2+:~|~`0t~d~2+', [Horas, Minutos, Segs]).

leer_id(Id) :-
    read_line_to_string(user_input, IdTexto),
    normalize_space(string(IdLimpio), IdTexto),
    atom_string(Id, IdLimpio).

buscar_por_id(Id, [student(Id, Nombre, Estado, Tiempo, Entrada)|_], student(Id, Nombre, Estado, Tiempo, Entrada)) :-
    !.
buscar_por_id(Id, [_|Resto], Estudiante) :-
    buscar_por_id(Id, Resto, Estudiante).
buscar_por_id(_, [], _) :-
    fail.

reemplazar_estudiante(_, _, [], []).
reemplazar_estudiante(IdBuscado, Nuevo, [student(IdBuscado, _, _, _, _)|Resto], [Nuevo|Resto]) :-
    !.
reemplazar_estudiante(IdBuscado, Nuevo, [X|Resto], [X|RestoActualizado]) :-
    reemplazar_estudiante(IdBuscado, Nuevo, Resto, RestoActualizado).

registrar_entrada :-
    estudiantes_memoria(ListaActual),
    write('Ingrese el ID del estudiante: '),
    leer_id(Id),
    ( buscar_por_id(Id, ListaActual, student(Id, Nombre, false, Tiempo, _)) ->
        tiempo_actual_epoch(Ahora),
        Nuevo = student(Id, Nombre, true, Tiempo, Ahora),
        reemplazar_estudiante(Id, Nuevo, ListaActual, ListaNueva),
        actualizar_memoria_y_archivo(ListaNueva),
        formatear_hora(Ahora, HoraTxt),
        format('Entrada registrada correctamente a las ~w.~n', [HoraTxt])
    ; buscar_por_id(Id, ListaActual, student(Id, _, true, _, _)) ->
        writeln('El estudiante ya se encuentra dentro de la universidad.')
    ; writeln('No se encontro un estudiante con ese ID.')
    ).

registrar_salida :-
    estudiantes_memoria(ListaActual),
    write('Ingrese el ID del estudiante: '),
    leer_id(Id),
    ( buscar_por_id(Id, ListaActual, student(Id, Nombre, true, TiempoAcumulado, HoraEntrada)),
      number(HoraEntrada),
      HoraEntrada > 0 ->
        tiempo_actual_epoch(Ahora),
        TiempoSesion is Ahora - HoraEntrada,
        NuevoAcumulado is TiempoAcumulado + TiempoSesion,
        Nuevo = student(Id, Nombre, false, NuevoAcumulado, none),
        reemplazar_estudiante(Id, Nuevo, ListaActual, ListaNueva),
        actualizar_memoria_y_archivo(ListaNueva),
        formatear_hora(Ahora, HoraTxt),
        formatear_duracion(TiempoSesion, DuracionTxt),
        format('Salida registrada correctamente a las ~w.~n', [HoraTxt]),
        format('Tiempo de esta sesion: ~w~n', [DuracionTxt])
    ; buscar_por_id(Id, ListaActual, student(Id, _, true, _, EntradaInvalida)),
      (EntradaInvalida == none ; EntradaInvalida == 0) ->
        writeln('El estudiante figura dentro, pero no tiene una hora de entrada valida.')
    ; buscar_por_id(Id, ListaActual, student(Id, _, false, _, _)) ->
        writeln('El estudiante no se encuentra actualmente dentro de la universidad.')
    ; writeln('No se encontro un estudiante con ese ID.')
    ).

buscar_estudiante_activo :-
    estudiantes_memoria(ListaActual),
    write('Ingrese el ID del estudiante: '),
    leer_id(Id),
    ( buscar_por_id(Id, ListaActual, student(Id, Nombre, true, TiempoAcumulado, HoraEntrada)),
      number(HoraEntrada),
      HoraEntrada > 0 ->
        tiempo_actual_epoch(Ahora),
        TiempoActual is TiempoAcumulado + (Ahora - HoraEntrada),
        formatear_hora(HoraEntrada, HoraEntradaTxt),
        formatear_duracion(TiempoActual, DuracionTxt),
        nl,
        writeln('--- INFORMACION DEL ESTUDIANTE ---'),
        format('ID: ~w~n', [Id]),
        format('Nombre: ~w~n', [Nombre]),
        writeln('Estado: Dentro de la universidad'),
        format('Hora de entrada actual: ~w~n', [HoraEntradaTxt]),
        format('Tiempo total acumulado: ~w~n', [DuracionTxt])
    ; buscar_por_id(Id, ListaActual, student(Id, _, true, _, EntradaInvalida)),
      (EntradaInvalida == none ; EntradaInvalida == 0) ->
        writeln('El estudiante existe y figura dentro, pero no tiene una hora de entrada valida.')
    ; buscar_por_id(Id, ListaActual, student(Id, _, false, _, _)) ->
        writeln('El estudiante existe, pero ya registro salida.')
    ; writeln('No se encontro un estudiante con ese ID.')
    ).

listar_estudiantes_desde_archivo :-
    cargar_estudiantes(ListaArchivo),
    retractall(estudiantes_memoria(_)),
    assertz(estudiantes_memoria(ListaArchivo)),
    nl,
    writeln('--- LISTA DE ESTUDIANTES CARGADA DESDE ARCHIVO ---'),
    ( ListaArchivo = [] ->
        writeln('No hay estudiantes registrados en University.txt.')
    ;
        imprimir_lista_estudiantes(ListaArchivo)
    ).

imprimir_lista_estudiantes([]).
imprimir_lista_estudiantes([student(Id, Nombre, Estado, TiempoAcumulado, HoraEntrada)|Resto]) :-
    estado_texto(Estado, EstadoTxt),
    formatear_duracion(TiempoAcumulado, DuracionTxt),
    ( Estado = true ->
        formatear_hora(HoraEntrada, HoraEntradaTxt)
    ;
        HoraEntradaTxt = 'Sin entrada activa'
    ),
    format('ID: ~w | Nombre: ~w | Estado: ~w | Tiempo acumulado: ~w | Entrada actual: ~w~n',
           [Id, Nombre, EstadoTxt, DuracionTxt, HoraEntradaTxt]),
    imprimir_lista_estudiantes(Resto).

estado_texto(true, 'Dentro').
estado_texto(false, 'Fuera').

actualizar_memoria_y_archivo(ListaNueva) :-
    retractall(estudiantes_memoria(_)),
    assertz(estudiantes_memoria(ListaNueva)),
    guardar_estudiantes(ListaNueva).