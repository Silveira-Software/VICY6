#!/usr/bin/env python3
"""Exporta resultados BENCH_RESULT sem caminhos absolutos ou saves (Python 3.10+)."""

import argparse
import hashlib
import json
import re
from pathlib import Path


PUBLIC_SWITCHES = (
    "VICTORY_THIN", "VICTORY_THIN_THREADS", "VICTORY_ASYNC_SUBMIT", "VICTORY_JOIN_PARTS",
    "VICTORY_JOIN_LISTS", "VICTORY_CARD_BUFFERS_MIN_KB", "VICTORY_CARD_BUFFERS_MB",
    "VICTORY_CARD_WINDOWS_MB", "VICTORY_DLSS_MODE", "VICTORY_DLSS_PRESET", "VICTORY_OUTPUT",
    "VICTORY_BVH_BUILDER", "VICTORY_FSR_FRAMEGEN", "VICTORY_FRAMEGEN_X", "VICTORY_PIPELINE_WORKERS",
    "VICTORY_TEXTURE_ROOM_PERCENT", "VICTORY_BENCH_WORLD_S", "VICTORY_BENCH_WARMUP_S",
    "VICTORY_BENCH_MIN_DRAWS", "VICTORY_BENCH_ABORT_S",
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--raiz-testes", type=Path, required=True)
    parser.add_argument("--saida", type=Path, required=True)
    parser.add_argument("--commit", help="Commit informado pelo operador; o hash do binário é conferido entre as sessões")
    args = parser.parse_args()
    runs, plans = [], []
    for folder in sorted(args.raiz_testes.iterdir()):
        plan_file = folder / "plano.local.json"
        if not folder.is_dir() or not plan_file.exists():
            continue
        plan_bytes = plan_file.read_bytes()
        plan = json.loads(plan_bytes.decode("utf-8-sig"))
        log_bytes = (folder / "runtime-err.txt").read_bytes()
        output_bytes = (folder / "runtime-out.txt").read_bytes()
        output = output_bytes.decode("utf-8-sig", errors="replace")
        matches = re.findall(r"^BENCH_RESULT: (.+)$", output, re.MULTILINE)
        if len(matches) != 1:
            raise ValueError(f"Sessão sem um único resultado concluído: {folder.name}")
        result = {}
        for key, value in re.findall(r"([a-z0-9_]+)=([0-9.]+)", matches[0]):
            result[key] = float(value) if "." in value else int(value)
        if set(result) != {"boot_s", "world_s", "frames", "median_fps", "mean_fps", "median_ms", "mean_ms", "p90_ms", "p99_ms", "avg_draws"}:
            raise ValueError("Formato de BENCH_RESULT inesperado")
        log = re.sub(r"\x1b\[[0-9;]*m", "", log_bytes.decode("utf-8-sig", errors="replace"))
        compiling = re.findall(r"(\d+) draws/frame, dropped \d+ without a host pipeline \((\d+) being made\)", log)
        resident = re.findall(r"host copies in the card's memory: (\d+) copies (\d+) MB", log)
        settings = plan["opcoes"]
        runs.append({
            "id": f"R{len(runs) + 1}", "sessao": folder.name, "perfil": plan["perfil"],
            "runtime_sha256": plan["binario_sha256"].lower(),
            "fonte_relativa": f"{folder.name}/runtime-err.txt",
            "sha256_log": hashlib.sha256(log_bytes).hexdigest(),
            "sha256_stdout": hashlib.sha256(output_bytes).hexdigest(),
            "sha256_plano_local": hashlib.sha256(plan_bytes).hexdigest(),
            "opcoes": {key: settings[key] for key in PUBLIC_SWITCHES if key in settings},
            "benchmark": result,
            "janelas_500_com_pipelines_compilando": sum(int(draws) >= 500 and int(count) > 0 for draws, count in compiling),
            "buffers_na_vram_ultimo_registro": {"copias": int(resident[-1][0]), "mb": int(resident[-1][1])} if resident else None,
            "dlss_confirmado_no_stdout": "DLSS on" in output,
            "fsr3_ativo_no_stdout": "FSR 3 FG on" in output,
            "erros_mapeados": sorted(set(re.findall(r"memory allocation of \d+ bytes failed|unhandled exception 0x[0-9a-fA-F]+", log))),
        })
        plans.append(plan)
    if not runs:
        raise ValueError("Nenhuma sessão concluída")
    if len({run["runtime_sha256"] for run in runs}) != 1:
        raise ValueError("As sessões usam binários diferentes")
    if len({p["cache"] for p in plans}) != 1 or len({p["save_origem"] for p in plans}) != 1:
        raise ValueError("As sessões usam cache ou save de origem diferentes")
    result = {"esquema": 1, "runtime_commit_informado": args.commit,
              "metodo": "BENCH_RESULT do runtime; duração, aquecimento e mínimo de desenhos nas opções de cada sessão. Intervalos aceitos <10000 ms. mean_fps=1000/mean_ms; median_fps=1000/median_ms. P90/P99 por quadro aceito. Percurso de abertura, não replay determinístico. Cache compartilhado e aquecimento do sistema são fatores de variação.",
              "mesmo_binario_cache_e_save_origem": True, "sessoes": runs}
    args.saida.parent.mkdir(parents=True, exist_ok=True)
    args.saida.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"sessoes": len(runs), "quadros_aceitos": sum(r["benchmark"]["frames"] for r in runs)}))


if __name__ == "__main__":
    main()
