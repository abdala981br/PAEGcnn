# Auxílio a Deficientes Visuais com Redes Neurais Convolucionais (PAEG)

> **Nota importante sobre o desenvolvimento:** O progresso mais recente e o código funcional do aplicativo não estão nesta branch principal, mas distribuídos em outras branches do repositório.
> 
> Para acessar a versão mais atualizada (com a integração entre câmera, interface, modelo YOLO11n e síntese de voz), acesse a branch: **[`integracao-camera-interface`](https://github.com/abdala981br/PAEGcnn/tree/integracao-camera-interface)**  
> Você também pode visualizar todas as frentes de trabalho na [aba de branches do repositório](https://github.com/abdala981br/PAEGcnn/branches).

---

## Sobre o projeto

Este repositório faz parte de um **Projeto de Extensão (PAEG)** da UNESP (Rio Claro) cujo objetivo é desenvolver um aplicativo mobile em Flutter para auxiliar pessoas com deficiência visual durante a locomoção, utilizando **Redes Neurais Convolucionais (CNNs)** para detecção de obstáculos em tempo real e feedbacks acessíveis.

A proposta une técnicas de Visão Computacional e Inteligência Artificial ao desenvolvimento mobile, contribuindo para a autonomia e acessibilidade dos usuários (alinhado aos ODS 10 e 11).

---

## Reinício do projeto

Este repositório representa uma **nova implementação** do projeto.

Após uma análise do repositório original, constatamos que ele possuía baixo nível de completude, pouca organização e códigos de difícil entendimento e manutenção. Optamos por reiniciar o projeto do zero para adotar melhores práticas de desenvolvimento, organização e padronização desde o início.

* **Repositório anterior:** `<link>`

---

## Estado atual (branch `integracao-camera-interface`)

Na branch mais recente, as frentes de interface, modelo de detecção e integração já estão consolidadas em um único aplicativo Flutter com as seguintes características principais:

* **Fluxo de telas:** Permissão de câmera (`PermissionPage`), visualização principal com status do caminho (`MainPage`) e configurações de acessibilidade (`SettingsPage`).
* **Detecção de obstáculos:** Inferência local utilizando o modelo **YOLO11 Nano quantizado em 8 bits (`yolo11n_int8.tflite`)**, rodando em ciclos periódicos de análise (a cada 3 segundos) com filtro de confiança e mapeamento de classes em português.
* **Feedback acessível:** Anúncio automático por voz (**Text-to-Speech** em pt-BR) indicando o objeto detectado e sua posição aproximada (esquerda, centro ou direita), além de ajuste global de escala de fonte e alto contraste visual.

---

## Tecnologias utilizadas

* **Mobile:** Flutter e Dart
* **Visão Computacional / IA:** YOLO11 Nano (TFLite int8)
* **Principais recursos:** `camera`, `permission_handler`, TensorFlow Lite e Text-to-Speech (TTS)

---

## Próximos passos

* Persistência das configurações do usuário entre sessões.
* Implementação efetiva do feedback tátil (vibração).
* Validação completa do fluxo (câmera, permissões, detecção e áudio) em dispositivo físico.
* Eventual retreinamento do modelo com datasets específicos de obstáculos urbanos.

---

## Como executar (versão integrada)

1. Clone o repositório e mude para a branch mais recente:
   ```bash
   git clone [https://github.com/abdala981br/PAEGcnn.git](https://github.com/abdala981br/PAEGcnn.git)
   cd PAEGcnn
   git checkout integracao-camera-interface
