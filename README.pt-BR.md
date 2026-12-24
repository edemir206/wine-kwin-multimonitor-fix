# Correções do Wine para vários monitores no KWin (KDE Plasma, Wayland)

[English](README.md)

Patches para o **Wine 11.0** e um pequeno ajudante que corrigem como programas Windows se movem e maximizam no KDE
Plasma Wayland com vários monitores e escala fracionada. Feito para rodar o **Profit** (Nelogica) no Linux.

| Sintoma | Causa | Correção |
|---|---|---|
| Janela maximizada pisca ou se redimensiona sem parar | O KWin publica uma área útil única para todos os monitores, e o Wine deduz dela um tamanho um pouco diferente do que o KWin usa | `scripts/kwin-workareas.py` |
| Maximizar num monitor secundário manda a janela para o principal | O Wine não soma a origem do monitor a `ptMaxPosition` | patch 0001 |
| Depois de arrastar, os cliques caem longe do cursor | O KWin descarta pedidos de posição durante o arrasto, e o Wine espera a resposta para sempre | patches 0002 e 0003 |
| A janela gruda no cursor, ou o programa congela após arrastar | O programa vê os movimentos do mouse durante o arrasto e inicia outro dentro dele; o XWayland pode não perceber que o botão foi solto | patch 0004 |
| A janela pisca ao minimizar pela barra de tarefas | O programa faz uma animação própria antes de minimizar, e o Wine mostra a janela de novo nesse intervalo | patch 0006 |
| Letras borradas num monitor de escala menor que a dos outros | O Wine amplia a janela e o KWin a reduz de volta, misturando pixels nas duas vezes | patch 0005, [opcional](#letras-mais-nítidas) |

**Vai pedir ajuda a uma IA?** Passe o link deste repositório e peça que ela siga o [`AGENTS.md`](AGENTS.md). Por exemplo:

> Meu Profit pisca no Linux. Leia https://github.com/edemir206/wine-kwin-multimonitor-fix, siga o AGENTS.md e me ajude a
> resolver.

## Situação

Experimental. Funciona em **uma máquina**: Ubuntu 26.04, Plasma 6.6.7, três monitores em escalas 1 e 1,75, com o
Profit 5.0.4.51, um programa de 32 bits feito em Delphi que desenha a própria barra de título. Outros programas,
gerenciadores de janela e versões do Wine não foram testados. Relatos são bem-vindos, inclusive "não ajudou".

Os patches foram escritos com ajuda de IA (Claude) e testados à mão. **Não os envie ao Wine:** segundo relatos, o
projeto não aceita código gerado por IA (confira o Developer FAQ deles). Relatar o defeito com seus próprios passos e
registros é um caminho melhor.

## Instalar

Precisa de Plasma 6 em Wayland, Wine 11.0 em pasta própria (como o `winehq-stable`, em `/opt/wine-stable`), Docker,
`curl`, `xrandr`, `kreadconfig6`, Python 3 com PyGObject (`python3-gi`) e cerca de 2 GB livres.

    ./build.sh       # compila win32u.so e winex11.so num container; leva alguns minutos
    ./install.sh     # copia o seu Wine para ~/.local/opt/wine-kwin-fix e corrige a cópia

O Wine original e os seus prefixos não são alterados. Não há binários prontos: compile você mesmo.

## Usar

    WINEPREFIX=~/meu-prefixo wine-kwin 'C:\caminho\do\programa.exe'

Reabra o programa depois de mudar monitores, escala ou painéis. Para DPI, diagnóstico, limites conhecidos e o caso de
janelas abrindo no lugar errado, veja o [README em inglês](README.md).

Para remover: `./uninstall.sh`

## Letras mais nítidas

Se as letras parecem borradas ou suaves demais num monitor de escala menor que a maior, use `WINE_SCALE_FILTER=nearest`:

    WINE_SCALE_FILTER=nearest WINEPREFIX=~/meu-prefixo wine-kwin 'C:\caminho\do\programa.exe'

O Wine passa a repetir os pixels em vez de misturar, e a redução do KWin quase recupera a imagem original. Num monitor em
escala 1, ao lado de outros em 1,75, o contraste de linhas de 1 pixel na tela passou de 48% para 94%.

Vem desligado porque, nos monitores de escala maior, nada reduz a imagem de volta: as letras ficam nítidas, mas com
traços de espessura irregular. Desligar a suavização de fontes não resolve, porque o borrão vem da ampliação.

## Profit (Nelogica)

Com estas correções, o Profit funciona com janelas soltas em qualquer monitor: maximiza no monitor certo e pode ser
arrastado sem desalinhar o mouse. Podem ajudar se, no seu Linux:

- o Times & Trades ou a janela inteira pisca sem parar com o Profit maximizado;
- o Profit só funciona direito preso num monitor;
- depois de arrastar, o mouse está num lugar e o clique acontece em outro;
- a janela gruda no cursor ou o Profit congela depois de arrastar;
- o Profit pisca ao ser minimizado pela barra de tarefas.

Se o seu caso for outro, ou se não resolver, abra uma issue contando a distribuição, a versão do Plasma e do Profit, os
monitores e a escala de cada um. Não envie capturas com dados da sua conta. Com o Profit já instalado no prefixo, troque `USUARIO` pelo seu usuário:

    WINEPREFIX=~/meu-prefixo wine-kwin 'C:\users\USUARIO\AppData\Roaming\Nelogica\Profit\profitchart.exe'

- **Tamanho da interface:** com a maior escala em 1,75, `LogPixels=168` deu o tamanho certo.
- **Letras borradas:** no monitor em escala 1, `WINE_SCALE_FILTER=nearest` deixou o texto bem mais nítido. Veja
  [Letras mais nítidas](#letras-mais-nítidas).
- **Não resolvido:** às vezes o Profit trava na tela inicial, antes do login. Feche e abra de novo.
- **Use por sua conta e risco.** Teste no simulador antes de operar, e tenha outro meio de acesso à corretora.

## Licença

`patches/`: LGPL 2.1 ou posterior, como o Wine. O restante: MIT.

Projeto não oficial, sem vínculo com a Nelogica, o WineHQ ou o KDE nem apoio deles. O Profit é um produto da Nelogica e
não está incluído aqui. Os nomes são usados só para indicar compatibilidade.
