import 'package:flutter_test/flutter_test.dart';
import 'package:iapsal_flutter/calculators/calcul_salaire.dart';
import 'package:iapsal_flutter/l10n/libelles_resultat.dart';
import 'package:iapsal_flutter/models/salaire.dart';
import 'package:iapsal_flutter/services/pdf_simulation_service.dart';

/// Tests du service de generation PDF.
///
/// Ces tests appellent `PdfSimulationService`, c'est-a-dire exactement le
/// code que `ResultatPage._genererEtPartagerPDF` execute. La limitation P-2
/// du rapport 21 (le test reimplementait la mise en page) est levee.
void main() {
  Salaire simulation() {
    final sal = Salaire()
      ..dBrut = 3000
      ..iAnnee = 2026
      ..iMois = 8
      ..datePaie = DateTime(2026, 8, 1)
      ..dHMC = 173
      ..iclasse = 100
      ..iMutualite = 1
      ..facteurBonusMalus = 1.0
      ..santeAuTravailApplicable = true
      ..bCalculCI = true
      ..heuresContractuelles = 173.0
      ..moisComplet = true;
    CalculSalaire().calculBrutNet(sal);
    return sal;
  }

  const service = PdfSimulationService();

  group('PDF — generation reelle par le service partage', () {
    test('P1 — le document est produit et porte la signature %PDF-', () async {
      final sal = simulation();
      final octets = await service.genererOctets(
        salaire: sal,
        lib: LibellesResultat.pourLangue('fr'),
        libellePartsPatronales: 'Parts patronales',
      );
      expect(octets, isNotEmpty);
      expect(octets.length, greaterThan(1000));
      expect(String.fromCharCodes(octets.take(5)), '%PDF-');
    });

    test('P2 — les quatre locales produisent un document valide', () async {
      final sal = simulation();
      for (final code in ['fr', 'en', 'de', 'lb']) {
        final lib = LibellesResultat.pourLangue(code);
        final octets = await service.genererOctets(
          salaire: sal,
          lib: lib,
          libellePartsPatronales: 'Parts patronales',
        );
        expect(String.fromCharCodes(octets.take(5)), '%PDF-',
            reason: 'locale $code');
        expect(octets.length, greaterThan(1000), reason: 'locale $code');
        expect(lib.coutEmployeur, isNotEmpty, reason: 'locale $code');
        expect(lib.cotisationsPatronales, isNotEmpty, reason: 'locale $code');
      }
    });

    test('P3 — les libelles distinguent bien les quatre langues', () {
      expect(LibellesResultat.pourLangue('fr').coutEmployeur, 'Coût employeur');
      expect(LibellesResultat.pourLangue('en').coutEmployeur, 'Employer cost');
      expect(LibellesResultat.pourLangue('de').coutEmployeur,
          isNot(LibellesResultat.pourLangue('fr').coutEmployeur));
      expect(LibellesResultat.pourLangue('lb').coutEmployeur,
          isNot(LibellesResultat.pourLangue('en').coutEmployeur));
    });

    test('P4 — les donnees metier injectees sont coherentes', () {
      final sal = simulation();
      expect(sal.dNet, greaterThan(0));
      expect(sal.cotisationsPatronales(), greaterThan(0));
      expect(sal.coutEmployeur(),
          closeTo(sal.dBrut + sal.cotisationsPatronales(), 0.005));
      expect(sal.libellePeriode, isNotEmpty);
      expect(
        sal.lignes
            .where((l) => l.nature == NatureCotisation.patronale)
            .length,
        6,
      );
    });

    test('P5 — aucune exception lors de la construction du document', () {
      final sal = simulation();
      expect(
        () => service.construireDocument(
          salaire: sal,
          lib: LibellesResultat.pourLangue('fr'),
          libellePartsPatronales: 'Parts patronales',
        ),
        returnsNormally,
      );
    });
  });
}
