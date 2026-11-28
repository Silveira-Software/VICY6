#!/usr/bin/env python3
"""Exporta somente telemetria numérica das sessões de 28/11/2026 (Python 3.10+).

Uso: python tools/Consolidar-Testes.py --raiz F:\\GTAVI --saida docs/testes/dados
Os logs originais permanecem locais. Nenhum jogo é iniciado por este script.
"""

import argparse
import csv
import hashlib
import json
import math
import re
from datetime import datetime, timedelta, timezone
from pathlib import Path


# Uma fonte por sessão: stderr e log interno são espelhos, não novas rodadas.
RUNS = [
    ("T01", "Boot: falha de memória", "Dados-PC/logs/first-boot-console.txt"),
    ("T02", "Boot após fechar aplicativos", "Dados-PC/logs/boot-after-closing-apps.txt"),
    ("T03", "Inicialização padrão: tela preta", "Dados-PC/logs/victory-nvidia-play-20261128-112349-39680.log"),
    ("T04", "Series S inicial", "Diagnostico-Video/series-s-stderr.txt"),
    ("T05", "Series X: tela preta e memória", "Diagnostico-Video/series-x-stderr.txt"),
    ("T06", "Oficial DLSS: abertura", "Diagnostico-Video/official-dlss-stderr.txt"),
    ("T07", "Primeiro 3D: esgotamento de commit", "Diagnostico-Video/retry-3d-20261128-090604-err.txt"),
    ("T08", "Referência após ampliar paginação", "Diagnostico-Video/validacao-paginacao-20261128-091153-err.txt"),
    ("T09", "Envio assíncrono", "Diagnostico-Video/logs/victory-nvidia-play-20261128-125251-35128.log"),
    ("T10", "Agrupamento JOIN_PARTS=8", "Diagnostico-Video/logs/victory-nvidia-play-20261128-130251-20676.log"),
    ("T11", "Grosterr ec47946", "Diagnostico-Video/Grosterr-ec47946/logs/victory-20261128-101353.log"),
    ("T12", "ScarlettPort v0.5.7", "Diagnostico-Video/ScarlettPort-v0.5.7/logs/scarlett-20261128-104447-1-err.txt"),
    ("T13", "Retomada oficial aquecida", "Diagnostico-Video/logs/victory-nvidia-play-20261128-134740-40928.log"),
    ("T14", "THIN=1 e espera de pipeline de 16 ms", "Diagnostico-Video/logs/victory-nvidia-play-20261128-144846-28376.log"),
    ("T15", "Quality preset K: primeira rodada", "Diagnostico-Video/logs/victory-nvidia-play-20261128-152606-27072.log"),
    ("T16", "Quality preset K: segunda rodada", "Diagnostico-Video/logs/victory-nvidia-play-20261128-153336-34388.log"),
    ("T17", "Quality preset K: sem janela acima do filtro", "Diagnostico-Video/logs/victory-nvidia-play-20261128-154006-11944.log"),
    ("T18", "Quality preset K: sessão longa", "Diagnostico-Video/logs/victory-nvidia-play-20261128-154100-26700.log"),
    ("T19", "Quality preset default: sessão longa", "Diagnostico-Video/logs/victory-nvidia-play-20261128-161140-19064.log"),
    ("T20", "Acontese v0.2.4: crash no carregamento", "Runtime-PC/AconteseNvidia-v0.2.4/acontese/dados/logs/acontese-1795882159.log"),
    ("T21", "Acontese v0.2.4: BVH ativo e cena incompleta", "Runtime-PC/AconteseNvidia-v0.2.4/acontese/dados/logs/acontese-1795884303.log"),
    ("T22", "Acontese v0.2.4: tentativa curta", "Runtime-PC/AconteseNvidia-v0.2.4/acontese/dados/logs/acontese-1795884503.log"),
    ("T23", "Acontese v0.2.4: falha de alocação", "Runtime-PC/AconteseNvidia-v0.2.4/acontese/dados/logs/acontese-1795884975.log"),
    ("T24", "Recuperação oficial sem RT/FG", "Diagnostico-Video/logs/victory-nvidia-play-20261128-165110-19924.log"),
    ("T25", "FSR 3 2x com DLSS Quality", "Diagnostico-Video/Perfil-FSR30/20261128-135839-1860/logs/victory-nvidia-play-20261128-165840-9404.log"),
    ("T26", "FSR 3 2x com DLSS Performance", "Diagnostico-Video/Perfil-FSR30/20261128-140105-16732/logs/victory-nvidia-play-20261128-170106-5036.log"),
]

ANSI = re.compile(r"\x1b\[[0-9;]*m")
FRAME = re.compile(
    r"^(?P<utc>\S+)\s+INFO\s+(?:victory|scarlett)_gpu::host: "
    r"(?P<fps>[\d.]+) fps, (?P<ms>[\d.]+) ms/frame \("
    r"(?P<prep>[\d.]+) preparing: copies (?P<copies>[\d.]+) ms [^;]*; "
    r"(?:(?P<gpu>[\d.]+) on the GPU; )?"
    r"(?P<back>[\d.]+) copying back [^\n]*?\), (?P<draws>\d+) draws/frame, "
    r"dropped (?P<dropped>\d+) without a host pipeline \((?P<compiling>\d+) being made\)"
    r"(?: and (?P<indirect>\d+) indirect)?"
    r"(?: \((?P<left_out>\d+) of all these left out on purpose)?"
)
SWITCH = re.compile(r"\b((?:VICTORY|SCARLETT)_[A-Z0-9_]+)=([A-Za-z0-9.,_-]+)(?=\s|$)")
ALLOWED = {
    "THIN", "JOIN_PARTS", "ASYNC_SUBMIT", "DLSS_MODE", "DLSS_PRESET", "FRAMEGEN_X",
    "FSR_FRAMEGEN", "BVH_BUILDER", "RT_RESOLVE", "PIPELINE_WAIT_MS", "PIPELINE_WORKERS",
    "PLACED_ORDER", "PLACED_READS", "FRAME_INTERVAL_US", "WATER_LIGHT", "MEMORY_CARD_MB",
    "TEXTURE_ROOM_PERCENT", "EARLY_DEPTH", "HOST_WAVE", "MENU_S_RES", "MENU_RES",
    "SCREEN_WAIT_MS", "FULLSCREEN", "LEAVE_OUT", "STREAMLINE_PRESENT",
}
FIELDS = {"fps": "fps_renderizado", "ms": "quadro_ms", "prep": "preparacao_ms",
          "copies": "copias_na_preparacao_ms", "gpu": "gpu_ms_registrado",
          "back": "copia_retorno_ms", "draws": "desenhos", "dropped": "descartados_sem_pipeline",
          "compiling": "pipelines_em_compilacao", "indirect": "descartados_indiretos",
          "left_out": "omitidos_intencionalmente"}
INTS = {"draws", "dropped", "compiling", "indirect", "left_out"}


def percentile(values, fraction):
    values = sorted(v for v in values if v is not None)
    return round(values[max(0, math.ceil(len(values) * fraction) - 1)], 1) if values else None


def summary(rows):
    if not rows:
        return None
    result = {"janelas": len(rows), "janelas_aquecidas": sum(r["pipelines_em_compilacao"] == 0 for r in rows),
              "primeira_amostra_utc": rows[0]["utc"], "ultima_amostra_utc": rows[-1]["utc"]}
    for field in FIELDS.values():
        values = [r[field] for r in rows if r[field] is not None]
        result[field] = {"min": min(values), "p10": percentile(values, .1), "p50": percentile(values, .5),
                         "p95": percentile(values, .95), "max": max(values)} if values else None
    return result


def parse_run(root, spec):
    ident, name, relative = spec
    raw = (root / relative).read_bytes()
    text = ANSI.sub("", raw.decode("utf-8-sig", errors="replace"))
    rows, switches, fg, rt = [], {}, [], []
    all_times = []
    for line in text.splitlines():
        tm = re.match(r"(2026-11-28T[\d:.]+Z)\s", line)
        if tm:
            all_times.append(tm[1])
        if line.startswith("# console="):
            for key, value in SWITCH.findall(line):
                if key.split("_", 1)[1] in ALLOWED:
                    switches[key] = value
        frame = FRAME.match(line)
        if frame:
            row = {"teste": ident, "utc": frame["utc"]}
            for source, dest in FIELDS.items():
                value = frame[source]
                row[dest] = (int(value) if source in INTS else float(value)) if value is not None else None
            rows.append(row)
        match = re.search(r"FSR 3 frame generation: (\d+) presents with it on .*?, (\d+) off, (\d+) prepare dispatches failed", line)
        if match:
            fg.append({"utc": line.split()[0], "presents_on": int(match[1]),
                       "presents_off": int(match[2]), "falhas_prepare": int(match[3])})
        match = re.search(r"the ray-tracing structure builder runs:.*?pipelines\s*=\s*(\d+)", line)
        if match:
            rt.append({"utc": line.split()[0], "pipelines": int(match[1])})
    errors = {}
    for match in re.finditer(r"memory allocation of \d+ bytes failed|unhandled exception 0x[0-9a-fA-F]+|os error 1455", text):
        errors[match[0]] = errors.get(match[0], 0) + 1
    selected = [r for r in rows if r["desenhos"] >= 500]
    heated = [r for r in selected if r["pipelines_em_compilacao"] == 0]
    start = min(all_times) if all_times else None
    end = max(all_times) if all_times else None
    run = {"id": ident, "nome": name, "fonte_relativa": relative, "bytes": len(raw),
           "sha256": hashlib.sha256(raw).hexdigest(), "primeiro_registro_utc": start,
           "ultimo_registro_utc": end,
           "primeiro_registro_brasilia": datetime.fromisoformat(start.replace("Z", "+00:00")).astimezone(timezone(timedelta(hours=-3))).isoformat() if start else None,
           "switches_no_cabecalho": switches, "todas_as_janelas": summary(rows),
           "minimo_500_desenhos": summary(selected), "minimo_500_desenhos_aquecido": summary(heated),
           "erros_linhas_correspondentes": errors,
           "ray_tracing_construtor_confirmado": rt,
           "fsr3_contadores_por_registro": fg}
    return run, selected


def memory_summary(root, relative):
    raw = (root / relative).read_bytes()
    entries = []
    for line in raw.decode("utf-8-sig").splitlines()[1:]:
        parts = line.split(",")
        if len(parts) == 7:  # CSV histórico com vírgulas decimais sem aspas.
            values = [float(parts[i] + "." + parts[i + 1]) for i in (1, 3, 5)]
        elif len(parts) == 4:
            values = list(map(float, parts[1:]))
        else:
            raise ValueError(f"CSV de memória inesperado: {relative}")
        entries.append((parts[0], *values))
    peak = max(entries, key=lambda x: x[1])
    return {"fonte_relativa": relative, "sha256": hashlib.sha256(raw).hexdigest(), "amostras": len(entries),
            "primeira_amostra": entries[0][0], "ultima_amostra": entries[-1][0],
            "pico_commit_gib": peak[1], "limite_no_pico_gib": peak[2], "hora_pico": peak[0],
            "pico_privado_processo_gib": max(x[3] for x in entries)}


def support_data(root):
    """Campos explicitamente permitidos; não exporta caminhos/ambiente completos."""
    def read(relative):
        raw = (root / relative).read_bytes()
        return json.loads(raw.decode("utf-8-sig")), {"fonte_relativa": relative, "sha256": hashlib.sha256(raw).hexdigest()}

    boot, boot_source = read("Dados-PC/diagnostico-boot.json")
    environment, env_source = read("BuildTools/environment-repair.json")
    backups = []
    for relative in ("Backups-VICY6/victory-20261128-093013-322/resumo-local.json",
                     "Backups-VICY6/victory-20261128-111922-060/resumo-local.json"):
        data, source = read(relative)
        folders = []
        for entry in data["Pastas"]:
            if entry["Pasta"] not in ("shaders", "pipelines"):
                raise ValueError("Categoria de backup não reconhecida")
            folders.append({"pasta": entry["Pasta"], "arquivos": int(entry["Arquivos"]), "bytes": int(entry["Bytes"])})
        backups.append({**source, "data": data["Data"], "pastas": folders})
    warm_relative = "Diagnostico-Video/warm-used-stdout.txt"
    raw = (root / warm_relative).read_bytes()
    warm = re.search(r"(\d+) made in (\d+) s .*?median ([\d.]+), p90 ([\d.]+), p99 ([\d.]+), most ([\d.]+), sum (\d+) s", raw.decode())
    if warm is None:
        raise ValueError("Formato de warm não reconhecido")
    return {
        "boot": {**boot_source, **{key: boot[key] for key in ("checkedAtUtc", "missingImports", "attemptedAllocationBytes", "commitInUseAtFailureMiB", "commitLimitAtFailureMiB")}},
        "ambiente_compilacao": {**env_source, **{key: environment[key] for key in ("checkedAtUtc", "winget", "rustToolchain")}},
        "backups_cache": backups,
        "warm_used": {"fonte_relativa": warm_relative, "sha256": hashlib.sha256(raw).hexdigest(),
                      "pipelines": int(warm[1]), "tempo_decorrido_s": int(warm[2]),
                      "pipeline_ms_p50": float(warm[3]), "pipeline_ms_p90": float(warm[4]),
                      "pipeline_ms_p99": float(warm[5]), "pipeline_ms_max": float(warm[6]),
                      "soma_trabalho_paralelo_s": int(warm[7])},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--raiz", type=Path, required=True, help="Pasta local com Dados-PC e Diagnostico-Video")
    parser.add_argument("--saida", type=Path, required=True)
    args = parser.parse_args()
    runs, windows = [], []
    for spec in RUNS:
        run, selected = parse_run(args.raiz, spec)
        runs.append(run)
        windows.extend(selected)
    result = {"esquema": 1, "data": "2026-11-28", "fuso_relatorio": "America/Sao_Paulo (UTC-03:00)",
              "metodo": "Percentis por posto mais próximo, sem interpolação, sobre médias de janelas periódicas; não são percentis por quadro. Filtro >=500 desenhos não reconhece cenas. Aquecido significa somente 0 pipelines em compilação. Contadores FSR 3 não medem FPS exibido.",
              "fontes_deduplicadas": len(runs), "testes": runs, "apoio": support_data(args.raiz),
              "memoria": [memory_summary(args.raiz, f"Diagnostico-Video/{name}") for name in (
                  "retry-3d-20261128-090604-commit.csv", "validacao-paginacao-20261128-091153-commit.csv")]}
    args.saida.mkdir(parents=True, exist_ok=True)
    (args.saida / "2026-11-28-resumo.json").write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    with (args.saida / "2026-11-28-janelas.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["teste", "utc", *FIELDS.values()])
        writer.writeheader()
        writer.writerows(windows)
    print(json.dumps({"fontes": len(runs), "janelas_com_500_desenhos": len(windows), "arquivos": 2}))


if __name__ == "__main__":
    main()
