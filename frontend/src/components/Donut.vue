<script setup>
import { computed } from 'vue'

const props = defineProps({
  data: { type: Array, default: () => [] },
  size: { type: Number, default: 156 },
  thickness: { type: Number, default: 14 },
  centerLabel: { type: String, default: '总量' },
  centerValue: { type: String, default: '' },
  dark: { type: Boolean, default: false },
})

const total = computed(() => props.data.reduce((s, d) => s + Number(d.value || 0), 0) || 1)
const gradient = computed(() => {
  if (!props.data.length) return 'conic-gradient(#334155 0% 100%)'
  let start = 0
  const parts = props.data.map((d) => {
    const end = start + (Number(d.value) / total.value) * 100
    const seg = `${d.color} ${start.toFixed(2)}% ${end.toFixed(2)}%`
    start = end
    return seg
  })
  return `conic-gradient(${parts.join(', ')})`
})
</script>

<template>
  <div class="donut-wrap" :class="{ dark }">
    <div class="donut" :style="{ width: size + 'px', height: size + 'px', background: gradient }">
      <div class="donut-hole">
        <span class="donut-value">{{ centerValue || total }}</span>
        <span class="donut-label">{{ centerLabel }}</span>
      </div>
    </div>
    <div class="donut-legend">
      <div v-for="d in data" :key="d.name" class="donut-row">
        <span class="legend-dot" :style="{ background: d.color }"></span>
        <span class="donut-name">{{ d.name }}</span>
        <span class="donut-num">{{ d.value }}%</span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.donut-wrap {
  display: flex;
  align-items: center;
  gap: 24px;
}
.donut {
  border-radius: 50%;
  position: relative;
  flex-shrink: 0;
  display: grid;
  place-items: center;
}
.donut::after {
  content: "";
  position: absolute;
  inset: -6px;
  border-radius: 50%;
  border: 1px solid var(--border);
  opacity: 0.5;
}
.donut-hole {
  width: calc(100% - 28px);
  height: calc(100% - 28px);
  border-radius: 50%;
  background: var(--card);
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 1px;
  box-shadow: inset 0 0 0 1px var(--border);
}
.dark .donut-hole {
  background: #0b1226;
  box-shadow: inset 0 0 0 1px rgba(90, 140, 255, 0.2);
}
.donut-value {
  font-size: 22px;
  font-weight: 650;
  line-height: 1.2;
  font-variant-numeric: tabular-nums;
}
.donut-label {
  font-size: 10.5px;
  color: var(--muted);
}
.donut-legend {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 9px;
  min-width: 0;
}
.donut-row {
  display: flex;
  align-items: center;
  gap: 7px;
  font-size: 12px;
  color: var(--text-2);
}
.dark .donut-row {
  color: rgba(200, 220, 255, 0.75);
}
.legend-dot {
  width: 7px;
  height: 7px;
  border-radius: 2px;
  flex-shrink: 0;
}
.donut-name {
  color: var(--muted);
  white-space: nowrap;
}
.donut-num {
  margin-left: auto;
  font-variant-numeric: tabular-nums;
  font-weight: 500;
}
@media (max-width: 480px) {
  .donut-wrap {
    flex-direction: column;
  }
  .donut-legend {
    width: 100%;
  }
}
</style>
