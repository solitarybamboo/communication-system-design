from __future__ import annotations

from pathlib import Path
from typing import Iterable

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns
from scipy.io import loadmat


ROOT = Path(__file__).resolve().parents[1]
PLOT_DATA_DIR = ROOT / "results" / "plot_data"
RAW_DIR = ROOT / "results" / "raw"
OUTPUT_DIR = ROOT / "results" / "figures_ppt"

BER_FLOOR = 1e-6
BLER_FLOOR = 1e-4
NMSE_FLOOR = 1e-4
DPI = 260
LINE_WIDTH = 3.25
MARKER_SIZE = 38

ROUTE_COLORS = {
    "A": "#2A6F97",
    "B": "#F28E2B",
    "C": "#59A14F",
    "D": "#9C755F",
    "E": "#E15759",
    "Ideal": "#2A9D8F",
    "LS": "#F28E2B",
    "LMMSE2D": "#4C956C",
    "ZF": "#4E79A7",
    "MMSE": "#E15759",
    "Conv": "#4E79A7",
    "StrongCode": "#F28E2B",
}

DISPLAY_LABELS = {
    "A": "方案 A",
    "B": "方案 B",
    "C": "方案 C",
    "D": "方案 D",
    "E": "方案 E",
    "Ideal": "理想 CSI",
    "LS": "LS 估计",
    "LMMSE2D": "二维 LMMSE",
    "ZF": "ZF 检测",
    "MMSE": "MMSE 检测",
    "Conv": "卷积码",
    "StrongCode": "强编码",
    "SNR_at_BER_1em02": "BER = 1e-2",
    "SNR_at_BER_1em03": "BER = 1e-3",
}

ROUTE_ORDERS = {
    "abc": ["A", "B", "C"],
    "de": ["D", "E"],
    "cd": ["C", "D"],
    "route": ["A", "B", "C", "D", "E"],
    "estimator": ["Ideal", "LS", "LMMSE2D"],
    "detector": ["ZF", "MMSE"],
    "coding": ["Conv", "StrongCode"],
}

TARGET_COLORS = {
    "SNR_at_BER_1em02": "#2A6F97",
    "SNR_at_BER_1em03": "#C84C5A",
}


def ensure_output_dir() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


def configure_plotting() -> None:
    sns.set_theme(style="whitegrid", context="poster")
    mpl.rcParams["font.sans-serif"] = [
        "Microsoft YaHei",
        "SimHei",
        "Noto Sans CJK SC",
        "Source Han Sans SC",
        "PingFang SC",
        "Arial Unicode MS",
        "DejaVu Sans",
    ]
    mpl.rcParams["axes.unicode_minus"] = False
    mpl.rcParams["figure.facecolor"] = "#FBFBFA"
    mpl.rcParams["axes.facecolor"] = "#FBFBFA"
    mpl.rcParams["savefig.facecolor"] = "#FBFBFA"
    mpl.rcParams["axes.edgecolor"] = "#2E2E2E"
    mpl.rcParams["axes.linewidth"] = 1.1
    mpl.rcParams["grid.color"] = "#D7D7D7"
    mpl.rcParams["grid.linestyle"] = "--"
    mpl.rcParams["grid.linewidth"] = 0.95
    mpl.rcParams["axes.titleweight"] = "bold"
    mpl.rcParams["axes.titlesize"] = 24
    mpl.rcParams["axes.labelsize"] = 21
    mpl.rcParams["xtick.labelsize"] = 16
    mpl.rcParams["ytick.labelsize"] = 16
    mpl.rcParams["legend.fontsize"] = 15


def load_plot_csv(name: str) -> pd.DataFrame:
    df = pd.read_csv(PLOT_DATA_DIR / name)
    for col in ("Route", "LeftRoute", "RightRoute", "Estimator", "Detector", "Target"):
        if col in df.columns:
            df[col] = df[col].map(normalize_label)
    return df


def normalize_label(value: object) -> str:
    if pd.isna(value):
        return ""
    text = str(value)
    replacements = {
        "鏇村己缂栫爜": "StrongCode",
        "鏇村己缂栫爜(Conv浠ｇ悊)": "StrongCode",
        "뫘퓻긍쯤": "StrongCode",
    }
    if text in replacements:
        return replacements[text]
    if text not in ROUTE_COLORS and any(ord(ch) > 127 for ch in text):
        return "StrongCode"
    return text


def display_label(name: str) -> str:
    return DISPLAY_LABELS.get(name, name)


def route_color(name: str) -> str:
    return ROUTE_COLORS.get(name, "#5A5A5A")


def style_axes(ax: plt.Axes) -> None:
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)
    ax.spines["left"].set_linewidth(1.6)
    ax.spines["bottom"].set_linewidth(1.6)
    ax.grid(True, which="major", alpha=0.6)
    ax.grid(True, which="minor", alpha=0.2, linestyle=":")
    ax.set_axisbelow(True)


def save_figure(fig: plt.Figure, filename: str) -> Path:
    out_path = OUTPUT_DIR / filename
    fig.savefig(out_path, dpi=DPI, bbox_inches="tight")
    plt.close(fig)
    return out_path


def draw_log_curve(
    ax: plt.Axes,
    sub: pd.DataFrame,
    metric: str,
    *,
    floor: float,
    color: str,
    label: str,
) -> None:
    ordered = sub.sort_values("SNR_dB")
    x = ordered["SNR_dB"].to_numpy(dtype=float)
    y = ordered[metric].to_numpy(dtype=float)

    finite = np.isfinite(x) & np.isfinite(y)
    x = x[finite]
    y = y[finite]
    if x.size == 0:
        return

    y_plot = np.where(y <= 0, floor, y)
    y_plot = np.clip(y_plot, floor, None)
    markevery = max(1, x.size // 16)

    ax.plot(
        x,
        y_plot,
        color=color,
        linewidth=LINE_WIDTH,
        alpha=0.98,
        label=label,
        marker="o",
        markersize=5.2,
        markevery=markevery,
        markerfacecolor=color,
        markeredgewidth=0,
        zorder=3,
    )
    ax.scatter(
        x,
        y_plot,
        s=MARKER_SIZE,
        color=color,
        alpha=0.18,
        linewidths=0,
        zorder=2,
    )


def set_curve_axis(
    ax: plt.Axes,
    *,
    ylabel: str,
    floor: float,
    ceiling: float,
    title: str,
    threshold: float | None = None,
    threshold_label: str | None = None,
) -> None:
    ax.set_yscale("log")
    ax.set_ylim(floor, ceiling)
    ax.set_xlabel("SNR / dB")
    ax.set_ylabel(ylabel)
    ax.set_title(title, pad=12)
    if threshold is not None:
        ax.axhline(threshold, color="#3B3B3B", linewidth=1.8, linestyle="--", alpha=0.85)
        if threshold_label:
            ax.text(
                0.99,
                0.96,
                threshold_label,
                transform=ax.transAxes,
                ha="right",
                va="top",
                fontsize=12.5,
                color="#3F3F3F",
                bbox={"boxstyle": "round,pad=0.25", "facecolor": "#F3F3F1", "edgecolor": "#D3D3D3"},
            )
    style_axes(ax)


def finish_curve_figure(fig: plt.Figure, note: str | None = None) -> None:
    if note:
        fig.text(0.5, 0.015, note, ha="center", fontsize=11.5, color="#565656")
    fig.tight_layout(rect=(0, 0.03, 1, 1))


def threshold_at_target(sub: pd.DataFrame, target: float) -> float:
    ordered = sub.sort_values("SNR_dB")
    x = ordered["SNR_dB"].to_numpy(dtype=float)
    y = ordered["BER"].to_numpy(dtype=float)
    valid = np.isfinite(x) & np.isfinite(y) & (y > 0)
    x = x[valid]
    y = y[valid]
    if x.size < 2:
        return np.nan

    for idx in range(x.size - 1):
        left = y[idx]
        right = y[idx + 1]
        if (left - target) * (right - target) > 0:
            continue
        if np.isclose(left, right):
            return float(0.5 * (x[idx] + x[idx + 1]))
        ratio = (np.log10(target) - np.log10(left)) / (np.log10(right) - np.log10(left))
        return float(x[idx] + ratio * (x[idx + 1] - x[idx]))
    return np.nan


def annotate_threshold_points(
    ax: plt.Axes,
    threshold_df: pd.DataFrame,
    column: str,
    y_value: float,
    route_order: Iterable[str],
) -> None:
    threshold_map = threshold_df.set_index("Route")[column].to_dict()
    for route in route_order:
        x_val = threshold_map.get(route)
        if pd.isna(x_val):
            continue
        ax.scatter([x_val], [y_value], s=56, color=route_color(route), zorder=5, linewidths=0)
        ax.text(
            x_val + 0.08,
            y_value * 1.18,
            f"{display_label(route)} {x_val:.2f} dB",
            color=route_color(route),
            fontsize=10,
        )


def plot_route_family(
    csv_name: str,
    output_name: str,
    *,
    metric: str,
    route_order: list[str],
    title: str,
    ylabel: str,
    floor: float,
    threshold: float | None = None,
    threshold_label: str | None = None,
    figure_size: tuple[float, float] = (11.6, 7.0),
    note: str | None = None,
) -> Path:
    df = load_plot_csv(csv_name)
    fig, ax = plt.subplots(figsize=figure_size)

    for route in route_order:
        sub = df[df["Route"] == route]
        if sub.empty:
            continue
        draw_log_curve(
            ax,
            sub,
            metric,
            floor=floor,
            color=route_color(route),
            label=display_label(route),
        )

    set_curve_axis(
        ax,
        ylabel=ylabel,
        floor=floor,
        ceiling=1.0 if metric in {"BER", "BLER"} else max(1.0, np.nanmax(df[metric].to_numpy(dtype=float)) * 1.25),
        title=title,
        threshold=threshold,
        threshold_label=threshold_label,
    )
    ax.legend(frameon=False, loc="lower left", ncol=2, handlelength=3)
    finish_curve_figure(fig, note)
    return save_figure(fig, output_name)


def plot_pretty_abc_ber() -> Path:
    df = load_plot_csv("pretty_abc_ber.csv")
    threshold_df = load_plot_csv("pretty_abc_gain_thresholds.csv")

    fig, ax = plt.subplots(figsize=(11.8, 7.2))
    for route in ROUTE_ORDERS["abc"]:
        sub = df[df["Route"] == route]
        draw_log_curve(ax, sub, "BER", floor=BER_FLOOR, color=route_color(route), label=display_label(route))

    set_curve_axis(
        ax,
        ylabel="BER",
        floor=BER_FLOOR,
        ceiling=1.0,
        title="A/B/C 三种方案 BER 对比",
        threshold=1e-2,
        threshold_label="判读基准: BER = 1e-2",
    )
    annotate_threshold_points(ax, threshold_df, "SNR_at_BER_1em02", 1e-2, ROUTE_ORDERS["abc"])
    ax.legend(frameon=False, loc="lower left")
    finish_curve_figure(fig, "高 SNR 零误码点按展示下限截断并保持曲线连续，用于在对数坐标上更清晰地呈现整体趋势。")
    return save_figure(fig, "pretty_abc_ber.png")


def plot_pretty_abc_gain() -> Path:
    thresholds = load_plot_csv("pretty_abc_gain_thresholds.csv")
    gains = load_plot_csv("pretty_abc_gain_breakdown.csv")
    targets = ["SNR_at_BER_1em02", "SNR_at_BER_1em03"]

    fig, axes = plt.subplots(1, 2, figsize=(13.4, 6.4), gridspec_kw={"width_ratios": [1.25, 1]})

    ax = axes[0]
    long_df = thresholds.melt(id_vars="Route", value_vars=targets, var_name="Target", value_name="Threshold_dB")
    for target in targets:
        sub = long_df[long_df["Target"] == target].copy()
        sub["Route"] = pd.Categorical(sub["Route"], ROUTE_ORDERS["abc"], ordered=True)
        sub = sub.sort_values("Route")
        ax.plot(
            sub["Route"].astype(str),
            sub["Threshold_dB"],
            marker="o",
            linewidth=2.5,
            markersize=8,
            color=TARGET_COLORS[target],
            label=display_label(target),
        )
        for _, row in sub.iterrows():
            ax.text(
                row["Route"],
                row["Threshold_dB"] + 0.14,
                f"{row['Threshold_dB']:.2f}",
                ha="center",
                fontsize=10,
                color=TARGET_COLORS[target],
            )
    ax.set_xlabel("系统路线")
    ax.set_ylabel("达到目标 BER 所需 SNR / dB")
    ax.set_title("阈值位置", pad=10)
    style_axes(ax)
    ax.legend(frameon=False, loc="upper right")

    ax = axes[1]
    gains["Pair"] = gains["LeftRoute"] + " -> " + gains["RightRoute"]
    bars = ax.barh(
        gains["Pair"],
        gains["Gain_dB"],
        color=["#2A9D8F", "#4C956C"],
        alpha=0.92,
    )
    ax.axvline(0.0, color="#444444", linewidth=1.1)
    for bar, gain in zip(bars, gains["Gain_dB"]):
        ax.text(gain + 0.06, bar.get_y() + bar.get_height() / 2, f"+{gain:.2f} dB", va="center", fontsize=11)
    ax.set_xlabel("新增收益 / dB")
    ax.set_title("逐步增益拆解", pad=10)
    style_axes(ax)

    fig.suptitle("ABC 三种方案的增益拆解", y=1.02, fontsize=18, fontweight="bold")
    fig.tight_layout()
    return save_figure(fig, "pretty_abc_gain.png")


def plot_pretty_de_ber() -> Path:
    df = load_plot_csv("pretty_de_ber.csv")
    summary = load_plot_csv("pretty_de_summary.csv")

    fig, ax = plt.subplots(figsize=(11.4, 7.0))
    for route in ROUTE_ORDERS["de"]:
        sub = df[df["Route"] == route]
        draw_log_curve(ax, sub, "BER", floor=BER_FLOOR, color=route_color(route), label=display_label(route))

    set_curve_axis(
        ax,
        ylabel="BER",
        floor=BER_FLOOR,
        ceiling=1.0,
        title="D/E 两种方案 BER 对比",
        threshold=1e-2,
        threshold_label="判读基准: BER = 1e-2",
    )
    annotate_threshold_points(ax, summary, "SNR_at_BER_1em02", 1e-2, ROUTE_ORDERS["de"])
    ax.legend(frameon=False, loc="lower left")
    finish_curve_figure(fig, "E 路线在真实 TDL 信道下保持更低门限，适合作为最终展示方案。")
    return save_figure(fig, "pretty_de_ber.png")


def plot_pretty_de_summary() -> Path:
    df = load_plot_csv("pretty_de_summary.csv")
    targets = ["SNR_at_BER_1em02", "SNR_at_BER_1em03"]

    fig, axes = plt.subplots(1, 2, figsize=(13.2, 6.4))

    ax = axes[0]
    width = 0.34
    x = np.arange(len(df))
    for idx, target in enumerate(targets):
        vals = df[target].to_numpy(dtype=float)
        ax.bar(
            x + (idx - 0.5) * width,
            vals,
            width=width,
            label=display_label(target),
            color=TARGET_COLORS[target],
            alpha=0.9,
        )
        for x_val, val in zip(x + (idx - 0.5) * width, vals):
            ax.text(x_val, val + 0.12, f"{val:.2f}", ha="center", fontsize=10)
    ax.set_xticks(x)
    ax.set_xticklabels([display_label(route) for route in df["Route"]])
    ax.set_ylabel("达到目标 BER 所需 SNR / dB")
    ax.set_title("门限对比")
    style_axes(ax)
    ax.legend(frameon=False, loc="upper right")

    ax = axes[1]
    runtime_ratio = df["MeanRuntimeSec"] / df["MeanRuntimeSec"].min()
    route_labels = [display_label(route) for route in df["Route"]]
    bars = ax.bar(route_labels, runtime_ratio, color=[route_color(route) for route in df["Route"]], alpha=0.9)
    for bar, ratio, raw_val in zip(bars, runtime_ratio, df["MeanRuntimeSec"]):
        ax.text(
            bar.get_x() + bar.get_width() / 2,
            ratio + 0.06,
            f"{ratio:.1f}x\n{raw_val:.3f}s",
            ha="center",
            fontsize=10,
        )
    ax.set_ylabel("平均运行时间倍数")
    ax.set_title("复杂度对比")
    style_axes(ax)

    fig.suptitle("D/E 性能与复杂度对照", y=1.02, fontsize=18, fontweight="bold")
    fig.tight_layout()
    return save_figure(fig, "pretty_de_summary.png")


def plot_pretty_estimator_overview_cn() -> Path:
    df = load_plot_csv("pretty_estimator_overview_cn.csv")
    fig, axes = plt.subplots(1, 2, figsize=(14.0, 6.6))

    ax = axes[0]
    for route in ROUTE_ORDERS["estimator"]:
        sub = df[df["Route"] == route]
        threshold = threshold_at_target(sub, 1e-2)
        label = display_label(route)
        if np.isfinite(threshold):
            label = f"{label} ({threshold:.2f} dB)"
        draw_log_curve(ax, sub, "BER", floor=BER_FLOOR, color=route_color(route), label=label)
    set_curve_axis(
        ax,
        ylabel="BER",
        floor=BER_FLOOR,
        ceiling=1.0,
        title="不同信道估计器下的 BER",
        threshold=1e-2,
        threshold_label="判读基准: BER = 1e-2",
    )
    ax.legend(frameon=False, loc="lower left")

    ax = axes[1]
    for route in ROUTE_ORDERS["estimator"]:
        sub = df[df["Route"] == route]
        draw_log_curve(ax, sub, "NMSE", floor=NMSE_FLOOR, color=route_color(route), label=display_label(route))
    set_curve_axis(
        ax,
        ylabel="NMSE",
        floor=NMSE_FLOOR,
        ceiling=max(1.0, np.nanmax(df["NMSE"].to_numpy(dtype=float)) * 1.35),
        title="不同信道估计器下的 NMSE",
    )
    ax.legend(frameon=False, loc="lower left")

    fig.suptitle("信道估计器对系统性能的影响", y=1.02, fontsize=18, fontweight="bold")
    fig.tight_layout()
    return save_figure(fig, "pretty_estimator_overview_cn.png")


def plot_pretty_threshold_story() -> Path:
    df = load_plot_csv("pretty_threshold_story.csv")
    route_order = ROUTE_ORDERS["route"]
    targets = ["SNR_at_BER_1em02", "SNR_at_BER_1em03"]

    fig, axes = plt.subplots(1, 2, figsize=(13.8, 6.6))

    ax = axes[0]
    for target in targets:
        sub = df[df["Target"] == target].copy()
        sub["Route"] = pd.Categorical(sub["Route"], route_order, ordered=True)
        sub = sub.sort_values("Route")
        ax.plot(
            sub["Route"].astype(str),
            sub["Threshold_dB"],
            marker="o",
            linewidth=2.6,
            markersize=8,
            label=display_label(target),
            color=TARGET_COLORS[target],
        )
        for _, row in sub.iterrows():
            ax.text(
                row["Route"],
                row["Threshold_dB"] + 0.18,
                f"{row['Threshold_dB']:.2f}",
                ha="center",
                fontsize=9.5,
                color=TARGET_COLORS[target],
            )
    ax.set_xlabel("路线演进")
    ax.set_ylabel("达到目标 BER 所需 SNR / dB")
    ax.set_title("门限随系统演进的变化")
    style_axes(ax)
    ax.legend(frameon=False, loc="upper right")

    ax = axes[1]
    gain_wide = df.pivot(index="Route", columns="Target", values="Gain_vs_A_dB").reindex(route_order)
    width = 0.34
    x = np.arange(len(route_order))
    for idx, target in enumerate(targets):
        vals = gain_wide[target].to_numpy(dtype=float)
        bars = ax.bar(
            x + (idx - 0.5) * width,
            vals,
            width=width,
            color=TARGET_COLORS[target],
            alpha=0.9,
            label=display_label(target),
        )
        for bar, val in zip(bars, vals):
            if not np.isfinite(val):
                continue
            ax.text(
                bar.get_x() + bar.get_width() / 2,
                val + 0.08,
                f"{val:.2f}",
                ha="center",
                fontsize=9.5,
            )
    ax.set_xticks(x)
    ax.set_xticklabels([display_label(route) for route in route_order])
    ax.set_xlabel("路线演进")
    ax.set_ylabel("相对 A 的累计收益 / dB")
    ax.set_title("累计收益故事线")
    style_axes(ax)
    ax.legend(frameon=False, title="")

    fig.suptitle("系统路线门限故事线", y=1.02, fontsize=18, fontweight="bold")
    fig.tight_layout()
    return save_figure(fig, "pretty_threshold_story.png")


def plot_c_vs_d_curves() -> list[Path]:
    outputs = []
    outputs.append(
        plot_route_family(
            "c_vs_d_ber.csv",
            "c_vs_d_ber.png",
            metric="BER",
            route_order=ROUTE_ORDERS["cd"],
            title="C/D 两种方案 BER 对比",
            ylabel="BER",
            floor=BER_FLOOR,
            threshold=1e-2,
            threshold_label="判读基准: BER = 1e-2",
            note="D 路线引入真实信道与接收链升级后，门限位置出现明显变化。",
        )
    )
    outputs.append(
        plot_route_family(
            "c_vs_d_bler.csv",
            "c_vs_d_bler.png",
            metric="BLER",
            route_order=ROUTE_ORDERS["cd"],
            title="C/D 两种方案 BLER 对比",
            ylabel="BLER",
            floor=BLER_FLOOR,
            note="BLER 更适合观察整帧可靠性变化。",
        )
    )
    return outputs


def plot_branch_curves() -> list[Path]:
    outputs = []
    outputs.append(
        plot_route_family(
            "branch_coding_ber.csv",
            "branch_coding_ber.png",
            metric="BER",
            route_order=ROUTE_ORDERS["coding"],
            title="E 路线编码分支 BER",
            ylabel="BER",
            floor=BER_FLOOR,
            threshold=1e-2,
            threshold_label="判读基准: BER = 1e-2",
            note="编码分支图例已统一清洗，适合直接用于答辩页展示。",
        )
    )
    outputs.append(
        plot_route_family(
            "branch_coding_bler.csv",
            "branch_coding_bler.png",
            metric="BLER",
            route_order=ROUTE_ORDERS["coding"],
            title="E 路线编码分支 BLER",
            ylabel="BLER",
            floor=BLER_FLOOR,
        )
    )
    outputs.append(
        plot_route_family(
            "branch_detector_ber.csv",
            "branch_detector_ber.png",
            metric="BER",
            route_order=ROUTE_ORDERS["detector"],
            title="E 路线检测器 BER",
            ylabel="BER",
            floor=BER_FLOOR,
            threshold=1e-2,
            threshold_label="判读基准: BER = 1e-2",
        )
    )
    outputs.append(
        plot_route_family(
            "branch_detector_bler.csv",
            "branch_detector_bler.png",
            metric="BLER",
            route_order=ROUTE_ORDERS["detector"],
            title="E 路线检测器 BLER",
            ylabel="BLER",
            floor=BLER_FLOOR,
        )
    )
    outputs.append(
        plot_route_family(
            "branch_estimator_ber.csv",
            "branch_estimator_ber.png",
            metric="BER",
            route_order=ROUTE_ORDERS["estimator"],
            title="E 路线估计器 BER",
            ylabel="BER",
            floor=BER_FLOOR,
            threshold=1e-2,
            threshold_label="判读基准: BER = 1e-2",
        )
    )
    outputs.append(
        plot_route_family(
            "branch_estimator_bler.csv",
            "branch_estimator_bler.png",
            metric="BLER",
            route_order=ROUTE_ORDERS["estimator"],
            title="E 路线估计器 BLER",
            ylabel="BLER",
            floor=BLER_FLOOR,
        )
    )
    outputs.append(
        plot_route_family(
            "branch_estimator_nmse.csv",
            "branch_estimator_nmse.png",
            metric="NMSE",
            route_order=ROUTE_ORDERS["estimator"],
            title="E 路线估计器 NMSE",
            ylabel="NMSE",
            floor=NMSE_FLOOR,
        )
    )
    return outputs


def plot_route_compare_heatmap() -> Path:
    df = load_plot_csv("route_compare_heatmap.csv")
    df["Route"] = pd.Categorical(df["Route"], ROUTE_ORDERS["route"], ordered=True)
    df = df.sort_values(["Route", "SNR_dB"])
    pivot = df.pivot(index="Route", columns="SNR_dB", values="Log10BER").reindex(ROUTE_ORDERS["route"])

    fig, ax = plt.subplots(figsize=(16.5, 4.8))
    sns.heatmap(
        pivot,
        cmap="rocket_r",
        ax=ax,
        cbar_kws={"label": "log10(BER)"},
        linewidths=0.0,
        linecolor="#FFFFFF",
    )
    ax.set_title("路线对比热图", pad=12)
    ax.set_xlabel("SNR / dB")
    ax.set_ylabel("路线")
    ax.set_yticklabels([display_label(route) for route in ROUTE_ORDERS["route"]], rotation=0)

    snr_values = pivot.columns.to_numpy(dtype=float)
    if snr_values.size > 0:
        tick_count = min(12, snr_values.size)
        tick_idx = np.linspace(0, snr_values.size - 1, tick_count, dtype=int)
        ax.set_xticks(tick_idx + 0.5)
        ax.set_xticklabels([f"{snr_values[idx]:.1f}" for idx in tick_idx], rotation=0)
    style_axes(ax)
    fig.tight_layout()
    return save_figure(fig, "route_compare_heatmap.png")


def plot_combo_heatmaps() -> list[Path]:
    outputs = []
    for csv_name, output_name, value_col, title, cbar_label in [
        ("branch_combo_heatmap.csv", "branch_combo_heatmap.png", "Log10BER", "估计器 x 检测器 BER 热图", "log10(BER)"),
        ("branch_combo_nmse_heatmap.csv", "branch_combo_nmse_heatmap.png", "Log10NMSE", "估计器 x 检测器 NMSE 热图", "log10(NMSE)"),
    ]:
        df = load_plot_csv(csv_name)
        df["Estimator"] = pd.Categorical(df["Estimator"], ROUTE_ORDERS["estimator"], ordered=True)
        df["Detector"] = pd.Categorical(df["Detector"], ROUTE_ORDERS["detector"], ordered=True)
        df = df.sort_values(["Estimator", "Detector"])
        pivot = df.pivot(index="Estimator", columns="Detector", values=value_col).reindex(
            index=ROUTE_ORDERS["estimator"],
            columns=ROUTE_ORDERS["detector"],
        )

        fig, ax = plt.subplots(figsize=(7.8, 5.8))
        sns.heatmap(
            pivot,
            annot=True,
            fmt=".2f",
            cmap="YlOrRd_r" if value_col == "Log10BER" else "crest",
            linewidths=1.0,
            linecolor="#FBFBFA",
            cbar_kws={"label": cbar_label},
            ax=ax,
        )
        ax.set_title(title, pad=12)
        ax.set_xlabel("检测器")
        ax.set_ylabel("估计器")
        ax.set_xticklabels([display_label(detector) for detector in ROUTE_ORDERS["detector"]], rotation=0)
        ax.set_yticklabels([display_label(estimator) for estimator in ROUTE_ORDERS["estimator"]], rotation=0)

        if "SNR_dB" in df.columns and not df["SNR_dB"].empty:
            ref_snr = df["SNR_dB"].iloc[0]
            fig.text(0.5, 0.01, f"参考切片 SNR = {ref_snr:.2f} dB", ha="center", fontsize=10, color="#606060")
        fig.tight_layout(rect=(0, 0.03, 1, 1))
        outputs.append(save_figure(fig, output_name))
    return outputs


def plot_satellite_channel_profile() -> Path:
    df = load_plot_csv("satellite_channel_profile.csv").sort_values("PathDelay_ns").reset_index(drop=True)
    fig, ax = plt.subplots(figsize=(11.8, 6.6))

    ax.axhline(df["AverageGain_dB"].min() - 2.0, color="#D7D7D7", linewidth=1.0)
    baseline = df["AverageGain_dB"].min() - 2.0
    ax.vlines(df["PathDelay_ns"], baseline, df["AverageGain_dB"], color="#7DA0B6", linewidth=1.5, alpha=0.8)
    scatter = ax.scatter(
        df["PathDelay_ns"],
        df["AverageGain_dB"],
        s=80 + 2200 * df["MeanPathPower"].to_numpy(dtype=float),
        c=df["MeanPathPower"],
        cmap="viridis",
        edgecolors="#FBFBFA",
        linewidths=1.0,
        alpha=0.92,
    )

    top_rows = df.nlargest(5, "MeanPathPower")
    for _, row in top_rows.iterrows():
        ax.text(
            row["PathDelay_ns"] + 20,
            row["AverageGain_dB"] + 0.5,
            f"#{int(row['PathIndex'])}",
            fontsize=10,
            color="#29465B",
        )

    cbar = fig.colorbar(scatter, ax=ax, pad=0.02)
    cbar.set_label("平均路径功率")
    ax.set_title("卫星/支撑信道轮廓图", pad=12)
    ax.set_xlabel("路径时延 / ns")
    ax.set_ylabel("平均路径增益 / dB")
    style_axes(ax)
    fig.tight_layout()
    return save_figure(fig, "satellite_channel_profile.png")


def first_spatial_slice(array_like: object) -> np.ndarray:
    arr = np.asarray(array_like)
    while arr.ndim > 2:
        arr = arr[0]
    return np.squeeze(arr)


def load_csi_debug_matrices() -> dict[str, np.ndarray] | None:
    mat_path = RAW_DIR / "branch_internal_results.mat"
    if not mat_path.exists():
        return None

    mat = loadmat(mat_path, squeeze_me=True, struct_as_record=False)
    branch = mat.get("branchInternal")
    if branch is None or not hasattr(branch, "csiLs") or not hasattr(branch, "csiLmmse"):
        return None

    ls_debug = branch.csiLs.debug
    lmmse_debug = branch.csiLmmse.debug
    if ls_debug is None or lmmse_debug is None:
        return None

    h_true = np.abs(first_spatial_slice(lmmse_debug.Htrue))
    h_ls = np.abs(first_spatial_slice(ls_debug.Hhat))
    h_lmmse = np.abs(first_spatial_slice(lmmse_debug.Hhat))
    h_err = np.abs(h_lmmse - h_true)
    return {"Htrue": h_true, "Hls": h_ls, "Hlmmse": h_lmmse, "ErrorAbs": h_err}


def plot_branch_csi_heatmaps() -> Path | None:
    matrices = load_csi_debug_matrices()
    if not matrices:
        return None

    base_stack = np.concatenate([matrices["Htrue"].ravel(), matrices["Hlmmse"].ravel()])
    base_vmin = np.percentile(base_stack, 1.0)
    base_vmax = np.percentile(base_stack, 99.4)
    ls_vmin = np.percentile(matrices["Hls"], 2.0)
    ls_vmax = np.percentile(matrices["Hls"], 99.0)
    err_vmax = np.percentile(matrices["ErrorAbs"], 99.5)
    panels = [
        (
            "Htrue",
            "真实信道 |H|",
            "viridis",
            base_vmin,
            base_vmax,
            mpl.colors.PowerNorm(gamma=0.72, vmin=base_vmin, vmax=base_vmax),
        ),
        (
            "Hls",
            "LS 估计 |H|",
            "magma",
            ls_vmin,
            ls_vmax,
            mpl.colors.PowerNorm(gamma=0.82, vmin=ls_vmin, vmax=ls_vmax),
        ),
        (
            "Hlmmse",
            "二维 LMMSE |H|",
            "YlGnBu",
            base_vmin,
            base_vmax,
            mpl.colors.PowerNorm(gamma=0.72, vmin=base_vmin, vmax=base_vmax),
        ),
        (
            "ErrorAbs",
            "LMMSE 误差 |Hhat-H|",
            "rocket_r",
            0.0,
            err_vmax,
            mpl.colors.Normalize(vmin=0.0, vmax=err_vmax),
        ),
    ]

    fig, axes = plt.subplots(2, 2, figsize=(12.8, 9.2))
    for ax, (key, title, cmap, vmin, vmax, norm) in zip(axes.flat, panels):
        sns.heatmap(
            matrices[key],
            cmap=cmap,
            vmin=vmin,
            vmax=vmax,
            norm=norm,
            ax=ax,
            cbar=True,
            cbar_kws={"shrink": 0.82},
        )
        ax.set_title(title, fontsize=13, pad=10)
        ax.set_xlabel("OFDM 符号")
        ax.set_ylabel("子载波")

    fig.suptitle("CSI Visualization", y=0.99, fontsize=18, fontweight="bold")
    fig.tight_layout(rect=(0, 0, 1, 0.97))
    return save_figure(fig, "branch_csi_heatmaps.png")


def load_constellation_debug_data() -> dict[str, np.ndarray] | None:
    mat_path = RAW_DIR / "branch_internal_results.mat"
    if not mat_path.exists():
        return None

    mat = loadmat(mat_path, squeeze_me=True, struct_as_record=False)
    branch = mat.get("branchInternal")
    if branch is None:
        return None

    if hasattr(branch, "constellationLsThreshold") and hasattr(branch, "constellationLmmseThreshold"):
        snapshots = [
            ("constellationLsThreshold", "门限附近 LS", "#E76F51", getattr(branch, "constellationSnrThreshold", np.nan)),
            ("constellationLmmseThreshold", "门限附近 二维 LMMSE", "#2A6F97", getattr(branch, "constellationSnrThreshold", np.nan)),
            ("constellationLsClean", "更高 SNR 下 LS", "#F28E2B", getattr(branch, "constellationSnrClean", np.nan)),
            ("constellationLmmseClean", "更高 SNR 下 二维 LMMSE", "#2A9D8F", getattr(branch, "constellationSnrClean", np.nan)),
        ]
        panels: list[dict[str, object]] = []
        for field_name, label, color, snr_db in snapshots:
            if not hasattr(branch, field_name):
                continue
            route_obj = getattr(branch, field_name)
            if not hasattr(route_obj, "debug") or route_obj.debug is None:
                continue
            debug = route_obj.debug
            if not hasattr(debug, "symHat"):
                continue
            tx_symbols = np.asarray(getattr(debug, "txSymbols", np.array([-1 + 0j, 1 + 0j], dtype=np.complex128))).reshape(-1)
            panels.append(
                {
                    "symbols": np.asarray(debug.symHat).reshape(-1),
                    "tx_symbols": tx_symbols,
                    "title": label,
                    "color": color,
                    "snr_db": float(np.asarray(snr_db).reshape(-1)[0]) if np.size(snr_db) else np.nan,
                }
            )
        if panels:
            return {"mode": "snapshot_grid", "panels": panels}

    if hasattr(branch, "csiLs") and hasattr(branch, "csiLmmse"):
        ls_debug = branch.csiLs.debug
        lmmse_debug = branch.csiLmmse.debug
        if ls_debug is None or lmmse_debug is None:
            return None
        return {
            "mode": "legacy",
            "panels": [
                {
                    "symbols": np.array([-1 + 0j, 1 + 0j], dtype=np.complex128),
                    "tx_symbols": np.array([-1 + 0j, 1 + 0j], dtype=np.complex128),
                    "title": "理想 BPSK 星座",
                    "color": "#2A9D8F",
                    "snr_db": np.nan,
                },
                {
                    "symbols": np.asarray(ls_debug.preEqSymbols).reshape(-1),
                    "tx_symbols": np.array([-1 + 0j, 1 + 0j], dtype=np.complex128),
                    "title": "均衡前接收符号",
                    "color": "#7C6A5B",
                    "snr_db": float(getattr(ls_debug, "snr_dB", np.nan)),
                },
                {
                    "symbols": np.asarray(ls_debug.symHat).reshape(-1),
                    "tx_symbols": np.asarray(getattr(ls_debug, "txSymbols", np.array([-1 + 0j, 1 + 0j], dtype=np.complex128))).reshape(-1),
                    "title": "LS 均衡后",
                    "color": "#E76F51",
                    "snr_db": float(getattr(ls_debug, "snr_dB", np.nan)),
                },
                {
                    "symbols": np.asarray(lmmse_debug.symHat).reshape(-1),
                    "tx_symbols": np.asarray(getattr(lmmse_debug, "txSymbols", np.array([-1 + 0j, 1 + 0j], dtype=np.complex128))).reshape(-1),
                    "title": "二维 LMMSE + MMSE 后",
                    "color": "#2A6F97",
                    "snr_db": float(getattr(lmmse_debug, "snr_dB", np.nan)),
                },
            ],
        }
    return None


def plot_constellation_cloud(
    ax: plt.Axes,
    symbols: np.ndarray,
    tx_symbols: np.ndarray,
    color: str,
    title: str,
    *,
    snr_db: float | None = None,
    lim: float = 2.8,
) -> None:
    ax.axhline(0.0, color="#CFCFCF", linewidth=1.0, zorder=0)
    ax.axvline(0.0, color="#CFCFCF", linewidth=1.0, zorder=0)
    ax.scatter(
        np.real(tx_symbols),
        np.imag(tx_symbols),
        s=120,
        facecolors="none",
        edgecolors="#2F2F2F",
        linewidths=1.6,
        zorder=4,
    )
    ax.scatter(
        symbols.real,
        symbols.imag,
        s=18,
        alpha=0.24,
        color=color,
        linewidths=0,
    )
    ax.set_xlim(-lim, lim)
    ax.set_ylim(-lim, lim)
    ax.set_aspect("equal", adjustable="box")
    if snr_db is not None and np.isfinite(snr_db):
        title = f"{title}\nSNR = {snr_db:.2f} dB"
    ax.set_title(title, pad=10)
    ax.set_xlabel("同相 I")
    ax.set_ylabel("正交 Q")
    style_axes(ax)


def plot_branch_constellation_story() -> Path | None:
    data = load_constellation_debug_data()
    if not data:
        return None

    fig, axes = plt.subplots(2, 2, figsize=(11.4, 10.2))
    panels = data["panels"]
    all_values = np.concatenate(
        [
            np.abs(np.concatenate([np.real(panel["symbols"]), np.imag(panel["symbols"])]))
            for panel in panels
        ]
    )
    lim = max(1.4, min(3.2, float(np.nanpercentile(all_values, 99.3))))

    for ax, panel in zip(axes.flat, panels):
        plot_constellation_cloud(
            ax,
            np.asarray(panel["symbols"]),
            np.asarray(panel["tx_symbols"]),
            str(panel["color"]),
            str(panel["title"]),
            snr_db=float(panel["snr_db"]) if np.isfinite(panel["snr_db"]) else None,
            lim=lim,
        )

    fig.suptitle("Constellation Evolution", y=0.98, fontsize=20, fontweight="bold")
    if data.get("mode") == "snapshot_grid":
        note = "这组图只展示检测后符号：上排看门限附近，下排看更高 SNR，可直接比较 LS 与二维 LMMSE 的聚类效果。"
    else:
        note = "当前结果仍是旧快照：它更适合展示恢复过程，不适合作为严格的收敛证据。"
    fig.text(
        0.5,
        0.015,
        note,
        ha="center",
        fontsize=11.5,
        color="#555555",
    )
    fig.tight_layout(rect=(0, 0.03, 1, 0.96))
    return save_figure(fig, "branch_constellation_story.png")


def build_generated_manifest(paths: list[Path]) -> Path:
    manifest_path = OUTPUT_DIR / "generated_manifest.csv"
    manifest = pd.DataFrame(
        {
            "Figure": [path.name for path in paths if path is not None],
            "Path": [str(path) for path in paths if path is not None],
        }
    )
    manifest.to_csv(manifest_path, index=False, encoding="utf-8-sig")
    return manifest_path


def main() -> None:
    ensure_output_dir()
    configure_plotting()

    generated: list[Path] = []
    generated.append(plot_pretty_abc_ber())
    generated.append(plot_pretty_abc_gain())
    generated.append(plot_pretty_de_ber())
    generated.append(plot_pretty_de_summary())
    generated.extend(plot_c_vs_d_curves())
    generated.append(plot_pretty_estimator_overview_cn())
    generated.append(plot_pretty_threshold_story())
    generated.extend(plot_branch_curves())
    generated.extend(plot_combo_heatmaps())
    generated.append(plot_route_compare_heatmap())
    generated.append(plot_satellite_channel_profile())

    csi_path = plot_branch_csi_heatmaps()
    if csi_path is not None:
        generated.append(csi_path)
    constellation_path = plot_branch_constellation_story()
    if constellation_path is not None:
        generated.append(constellation_path)

    manifest_path = build_generated_manifest(generated)
    print(f"Generated {len(generated)} figures under {OUTPUT_DIR}")
    print(f"Manifest written to {manifest_path}")


if __name__ == "__main__":
    main()
