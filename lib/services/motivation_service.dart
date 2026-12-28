import 'dart:math';
import '../models/alarm_model.dart';

class MotivationService {
  static final Random _random = Random();

  static const Map<MotivationTheme, List<String>> _quotes = {
    MotivationTheme.cyberFocus: [
      'SISTEMA ATIVO: Sua disciplina hoje define a realidade de amanhã.',
      'INICIALIZANDO EXECUÇÃO: Nenhum objetivo espera por quem aperta soneca.',
      'MODO FOCO: A diferença entre o plano e o resultado é levantar agora.',
      'PROTOCOLO DIÁRIO: Domine sua manhã e você dominará o dia inteiro.',
    ],
    MotivationTheme.stoicDiscipline: [
      'Ao amanhecer, quando tiver dificuldade para levantar, lembre-se: você nasceu para agir.',
      'Você tem poder sobre sua mente, não sobre eventos externos. Levante e execute.',
      'Não perca mais tempo discutindo o que um bom homem deve ser. Seja um.',
      'A dificuldade mostra o que os homens realmente são. Comece agora.',
    ],
    MotivationTheme.highEnergy: [
      'HORA DE BRILHAR! O mundo pertence a quem acorda com propósito!',
      'ENERGIA MÁXIMA! Hoje é uma nova chance de superar seus próprios limites!',
      'LEVANTA E VAI! Cada segundo conta para construir algo extraordinário!',
      'SEM DESCULPAS! Transforme essa manhã no seu melhor começo de semana!',
    ],
    MotivationTheme.calmClarity: [
      'Respire fundo. Um novo dia começa com clareza, calma e intenção.',
      'O silêncio da manhã é o melhor espaço para alinhar seus passos.',
      'Acorde sem pressa, mas com firmeza: cada pequeno passo constrói o caminho.',
      'Sua mente está limpa e pronta. Comece o dia com presença e equilíbrio.',
    ],
  };

  static String getRandomQuote(MotivationTheme theme) {
    final list = _quotes[theme] ?? _quotes[MotivationTheme.cyberFocus]!;
    return list[_random.nextInt(list.length)];
  }
}
