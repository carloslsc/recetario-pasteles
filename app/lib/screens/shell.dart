import 'package:flutter/material.dart';

import '../ui/tema.dart';
import 'ajustes_screen.dart';
import 'buscar_screen.dart';
import 'compras_screen.dart';
import 'despensa_screen.dart';
import 'escanear_screen.dart';
import 'gastos_screen.dart';
import 'importar_screen.dart';
import 'inicio_screen.dart';
import 'modelos_screen.dart';

/// Secciones principales de la app.
enum Seccion {
  recetas('Recetas', Icons.home_outlined, Icons.home),
  buscar('Buscar', Icons.search, Icons.search),
  escanear('Escanear', Icons.document_scanner_outlined, Icons.document_scanner),
  compras('Compras', Icons.shopping_cart_outlined, Icons.shopping_cart),
  modelos('Modelos 3D', Icons.view_in_ar_outlined, Icons.view_in_ar),
  importar('Importar hojas', Icons.table_chart_outlined, Icons.table_chart),
  despensa('Despensa', Icons.kitchen_outlined, Icons.kitchen),
  gastos('Administrador', Icons.bar_chart_outlined, Icons.bar_chart),
  ajustes('Ajustes', Icons.settings_outlined, Icons.settings);

  const Seccion(this.etiqueta, this.icono, this.iconoActivo);
  final String etiqueta;
  final IconData icono, iconoActivo;
}

/// Sección visible. Cualquier pantalla puede cambiarla: `seccionActual.value = Seccion.compras`.
final seccionActual = ValueNotifier<Seccion>(Seccion.recetas);

/// Estructura responsiva (RN-UI-01):
/// - Teléfono (< 600 px): barra inferior con 5 secciones.
/// - Tablet / iPad mini (600–1099 px): riel lateral compacto con todas.
/// - Escritorio (≥ 1100 px): menú lateral extendido con todas.
class Shell extends StatelessWidget {
  const Shell({super.key});

  static const _enBarraMovil = [Seccion.recetas, Seccion.buscar, Seccion.escanear, Seccion.compras, Seccion.modelos];

  Widget _pantalla(Seccion s) => switch (s) {
        Seccion.recetas => const InicioScreen(),
        Seccion.buscar => const BuscarScreen(),
        Seccion.escanear => const EscanearScreen(),
        Seccion.compras => const ComprasScreen(),
        Seccion.modelos => const ModelosScreen(),
        Seccion.importar => const ImportarScreen(),
        Seccion.despensa => const DespensaScreen(),
        Seccion.gastos => const GastosScreen(),
        Seccion.ajustes => const AjustesScreen(),
      };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Seccion>(
      valueListenable: seccionActual,
      builder: (context, actual, _) {
        final ancho = MediaQuery.sizeOf(context).width;
        final cuerpo = KeyedSubtree(key: ValueKey(actual), child: _pantalla(actual));

        if (ancho < Pantalla.movil) {
          final idx = _enBarraMovil.indexOf(actual);
          return Scaffold(
            body: SafeArea(bottom: false, child: cuerpo),
            bottomNavigationBar: NavigationBar(
              selectedIndex: idx < 0 ? 0 : idx,
              onDestinationSelected: (i) => seccionActual.value = _enBarraMovil[i],
              destinations: [
                for (final s in _enBarraMovil)
                  NavigationDestination(icon: Icon(s.icono), selectedIcon: Icon(s.iconoActivo), label: s == Seccion.modelos ? '3D' : s.etiqueta),
              ],
            ),
          );
        }

        final extendido = ancho >= Pantalla.escritorio;
        return Scaffold(
          body: SafeArea(
            child: Row(children: [
              _RielDesplazable(NavigationRail(
                extended: extendido,
                minExtendedWidth: 232,
                selectedIndex: Seccion.values.indexOf(actual),
                onDestinationSelected: (i) => seccionActual.value = Seccion.values[i],
                labelType: extendido ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
                  child: extendido
                      ? Text('Mi recetario', style: titulo(22))
                      : const Icon(Icons.cake_outlined, color: Paleta.acento, size: 28),
                ),
                destinations: [
                  for (final s in Seccion.values)
                    NavigationRailDestination(icon: Icon(s.icono), selectedIcon: Icon(s.iconoActivo), label: Text(s.etiqueta)),
                ],
              )),
              const VerticalDivider(width: 1, color: Paleta.borde),
              Expanded(child: cuerpo),
            ]),
          ),
        );
      },
    );
  }
}

/// En pantallas bajas (teléfono acostado) el menú lateral se desplaza en vez de cortarse.
class _RielDesplazable extends StatelessWidget {
  const _RielDesplazable(this.riel);
  final Widget riel;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(constraints: BoxConstraints(minHeight: c.maxHeight), child: IntrinsicHeight(child: riel)),
        ),
      );
}
