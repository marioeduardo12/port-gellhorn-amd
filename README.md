# Port Gellhorn 0.13.1 · Ajustes para Radeon

Patches experimentais em Rust para quem já tem o código-fonte do Port Gellhorn 0.13.1. O foco é diminuir a pressão sobre a VRAM, estabilizar texturas próximas e corrigir artefatos na RX 7600 de 8 GB. Projeto independente da comunidade.

> **Tem uma RX 580? Comece pelo [diagnóstico](#diagnóstico-sem-compilar).** A placa usa [GCN de 4ª geração](https://www.amd.com/en/support/downloads/drivers.html/graphics/radeon-600-500-400/radeon-rx-500-series/radeon-rx-580.html) e não tem suporte nativo aos [mesh shaders presentes em RDNA 2](https://gpuopen.com/rdna2/). Mesmo com 8 GB, ela pode ficar sem geometria ou falhar ao iniciar. Não testamos uma RX 580. Estes patches não emulam mesh shaders.

## O que muda

| Patch | Efeito | Alcance |
| --- | --- | --- |
| [01 · Texturas](patches/01-streaming.patch) | Reaproveita espaços nas páginas de memória antes de cobrar outra página, preserva o orçamento global e suaviza as transições entre níveis de detalhe. | A lógica de alocação é geral. A redução adaptativa de texturas é automática abaixo de 10 GiB. |
| [02 · VRAM e água](patches/02-pool.patch) | Reutiliza páginas compartilhadas em superfícies comuns. Mantém a cor HDR R11G11B10 isolada por padrão e limita a sobreposição com RGBA32F para proteger os contornos da água. | Modo compacto automático em GPUs AMD de até 8 GiB quando o pool compartilhado está em uso e as políticas relevantes estão no padrão. |
| [03 · Folhagem e reflexos](patches/03-visual.patch) | Adia o descarte de pixels em 109 variantes para estabilizar bordas de folhas. Reduz a 25% a amplitude de uma variação aleatória em `PS_CalculateGhosts`. | Só no adaptador identificado como `AMD Radeon RX 7600` no Windows com política padrão de `LARP_NO_LIVE_QUADS`. |

O ajuste de reflexos atua nas manchas coloridas de lente. O efeito observado depende da cena. A luz volumétrica que entra pelas janelas permanece igual.

## Diagnóstico sem compilar

No PowerShell, abra a pasta deste repositório e informe o caminho de um log local.

```powershell
.\Ler-Log.ps1 -Log 'C:\PortGellhorn\revictory\logs\gellhorn-AAAAMMDD-HHMMSS.log'
```

O script não inicia o jogo nem envia dados. Ele resume os sinais encontrados no arquivo.

- **MeshShaders_SM66** mostra o resultado do teste combinado de mesh shaders e Shader Model 6.6. Se falhar, o motor recusa as pipelines que usam esse estágio em `crates/larp-gpu/src/pipeline/host.rs`.
- **EnhancedBarriers** indica se o log registrou uma falha nesse requisito do D3D12. Ausência de mensagem não confirma suporte.
- **PoolCompactoMB** mostra a última alocação compacta registrada. **PicoVRAM_MB** inclui outros usos de VRAM do processo.
- **FPSmedio** é a média simples dos registros com mais de 1.000 chamadas de desenho por quadro. O filtro pode incluir carregamento. **UltimoFrameGen** não indica se a opção mudou no meio da sessão. Use uma sessão por configuração.

Para relatar um teste, abra uma issue com o modelo da placa, VRAM, versão do driver, resolução, perfil, estado do Frame Gen, resumo do script e o que apareceu na tela. Evite logs completos, caminhos pessoais, saves e arquivos do jogo.

## Aplicação no código-fonte

Use uma **cópia limpa e separada** da pasta `larp` de `port-gellhorn-source-0.13.1.zip`. O arquivo de origem usado na comparação tinha SHA-256 `5C43ABC0BFC5D675C075B9365F5D1126BCE0A02FDCE3C62BEC12BA3523D1380B`. Um checkout genérico do LARP pode ter arquivos diferentes.

Requisitos para compilar no Windows x64 incluem Git, Rust via rustup (o projeto fixa 1.98.1 MSVC), ferramentas C++ do Visual Studio e Windows SDK. O repositório contém só as diferenças, a licença e os utilitários. Não inclui o motor completo, o launcher, binários, arquivos do jogo ou caches.

```powershell
$fonte = 'C:\Projetos\port-gellhorn-0.13.1\larp'
.\Aplicar.ps1 -Larp $fonte -Conferir
.\Aplicar.ps1 -Larp $fonte
```

Continue apenas após a confirmação dos oito hashes. O script não altera sua instalação nem as configurações gráficas.

```powershell
Push-Location $fonte
cargo test --locked -p larp-shader -p larp-gpu --lib
cargo build --locked --release -p larp
Pop-Location
```

Depois de uma compilação bem-sucedida, feche o jogo e o launcher. Guarde uma cópia do `larp.exe` em uso fora da instalação. Substitua somente `port-gellhorn\engine\current\larp.exe` pelo novo `target\release\larp.exe` da pasta do fonte. Se usar `CARGO_TARGET_DIR`, procure o binário em `release` nesse diretório. A primeira abertura pode recompilar shaders.

**Reversão** — restaure o executável guardado com o jogo fechado. Para desfazer também as edições na cópia do fonte, execute `.\Aplicar.ps1 -Larp $fonte -Reverter`. A verificação de hashes recusa alterações locais inesperadas nos oito arquivos.

## Medição local na RX 7600

Em 1080p, perfil Series S, FSR Ultra Quality, limite de 30 FPS e Frame Gen desligado, o pool de 644 recursos passou de **1.714 para 786 MiB**. A diferença de **928 MiB** é do pool, não do consumo total da GPU. A comparação é com a versão intermediária que já isolava a imagem HDR.

Na sessão de aproximadamente dez minutos com o pool compacto, o leitor registrou **29,29 FPS** em 112 amostras e pico de 7.249 MB de VRAM. O carregamento entrou na média. As cenas variam e não há garantia de 30 FPS constantes. Essa medição foi feita **antes do patch visual**.

O teste de tradução comparou 196 shaders. Todos os 110 alterados passaram na validação DXIL e na criação de pipelines D3D12. Onze variantes com falha de assinatura já presente na referência ficaram inalteradas. Falta confirmar a qualidade visual em cenas equivalentes. Se houver artefatos, registre horário, clima e local para reproduzir.

## Origem e licença

Alterações locais de 16 de dezembro de 2026. Base do [Port Gellhorn](https://github.com/luannzin/port-gellhorn) de luannzin, revisão `fc1aacad10fd6b36d0f9a4afcc8590f21b1006f6`, sobre LARP `dfb857461bb539e645abc4ef4e2f17bf2c0bb257`, com os ajustes distribuídos no pacote de fontes 0.13.1.

Créditos às comunidades LARP, Clancy e VODKA / VODKA-RDNA. Referências técnicas nos patches incluem LARP #2411, #1816, #3027 e #3535, os trabalhos de ka1qux, hasmangreg, ivorycrayon e rison1337 e as exceções de estabilidade do VODKA-RDNA #63.

[GPL-3.0-or-later](LICENSE). As marcas pertencem aos respectivos titulares.
