<script setup>
import { computed } from 'vue'

const props = defineProps({
  labels: { type: Array, default: () => [] },
  series: { type: Array, default: () => [] },
  height: { type: Number, default: 230 },
  showGrid: { type: Boolean, default: true },
  area: { type: Boolean, default: true },
  dark: { type: Boolean, default: false },
})

const W = 760
const H = 260
const pad = { top: 18, right: 12, bottom: 26, left: 40 }

const maxValue = computed(() => {
  const all = props.series.flatMap((s) => s.values || [])
  const max = Math.max(1, ...all)
  const step = Math.pow(10, Math.floor(Math.log10(max)))
  return Math.ceil(max / step) * step
})

const gridLines = computed(() => {
  const count = 4
  return Array.from({ length: count + 1 }, (_, i) => {
    const y = pad.top + ((H - pad.top - pad.bottom) / count) * i
    return { y, value: Math.round(maxValue.value - (maxValue.value / count) * i) }
  })
})

function path(values) {
  const innerW = W - pad.left - pad.right
  const innerH = H - pad.top - pad.bottom
  const step = values.length > 1 ? innerW / (values.length - 1) : innerW
  return values
    .map((v, i) => {
      const x = pad.left + step * i
      const y = pad.top + innerH - (v / maxValue.value) * innerH
      return `${i === 0 ? 'M' : 'L'}${x.toFixed(1)},${y.toFixed(1)}`
    })
    .join(' ')
}

function areaPath(values) {
  const innerW = W - pad.left - pad.right
  const base = H - pad.bottom
  return `${path(values)} L${(pad.left + innerW).toFixed(1)},${base} L${pad.left},${base} Z`
}

const xLabels = computed(() => {
  const step = Math.ceil(props.labels.length / 6)
  return props.labels.map((l, i) => ({ label: l, x: pad.left + ((W - pad.left - pad.right) / Math.max(1, props.labels.length - 1)) * i, show: i % step === 0 || i === props.labels.length - 1 }))
})
</script>

<template>
  <div class="trend" :class="{ dark }">
    <svg :viewBox="`0 0 ${W} ${H}`" preserveAspectRatio="none" class="chart-svg">
      <defs>
        <linearGradient v-for="(s, i) in series" :key="'g' + i" :id="`area-${i}-${dark ? 'd' : 'l'}`" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" :stop-color="s.color" stop-opacity="0.28" />
          <stop offset="100%" :stop-color="s.color" stop-opacity="0.01" />
        </linearGradient>
      </defs>
      <g v-if="showGrid">
        <line v-for="(g, i) in gridLines" :key="i" :x1="pad.left" :x2="W - pad.right" :y1="g.y" :y2="g.y" class="grid-line" />
        <text v-for="(g, i) in gridLines" :key="'t' + i" :x="pad.left - 8" :y="g.y + 3.5" text-anchor="end" class="axis-text">{{ g.value }}</text>
      </g>
      <g v-for="(s, i) in series" :key="i">
        <path v-if="area" :d="areaPath(s.values)" :fill="`url(#area-${i}-${dark ? 'd' : 'l'})`" />
        <path :d="path(s.values)" fill="none" :stroke="s.color" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" />
      </g>
      <g>
        <text v-for="(l, i) in xLabels" :key="i" v-show="l.show" :x="l.x" :y="H - 7" text-anchor="middle" class="axis-text">{{ l.label }}</text>
      </g>
    </svg>
    <div class="legend">
      <span v-for="s in series" :key="s.name" class="legend-item">
        <span class="legend-dot" :style="{ background: s.color }"></span>{{ s.name }}
      </span>
    </div>
  </div>
</template>

<style scoped>
.trend {
  width: 100%;
}
.chart-svg {
  width: 100%;
  height: v-bind('height + "px"');
  display: block;
  overflow: visible;
}
.grid-line {
  stroke: var(--border);
  stroke-width: 1;
  stroke-dasharray: 3 4;
}
.dark .grid-line {
  stroke: rgba(120, 170, 255, 0.14);
}
.axis-text {
  fill: var(--subtle);
  font-size: 10px;
  font-family: var(--font);
}
.dark .axis-text {
  fill: rgba(170, 200, 255, 0.55);
}
.legend {
  display: flex;
  gap: 18px;
  justify-content: flex-end;
  padding: 0 6px;
  margin-top: 2px;
}
.legend-item {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-size: 11.5px;
  color: var(--muted);
}
.dark .legend-item {
  color: rgba(190, 215, 255, 0.7);
}
.legend-dot {
  width: 7px;
  height: 7px;
  border-radius: 2px;
}
</style>
