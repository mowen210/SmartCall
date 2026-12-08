<script setup>
import { computed } from 'vue'
import icons from '@/config/icons'

const props = defineProps({
  name: { type: String, default: 'circle' },
  size: { type: [Number, String], default: 18 },
  strokeWidth: { type: [Number, String], default: 1.7 },
})

const shape = computed(() => icons[props.name] || icons.circle)
</script>

<template>
  <svg
    :width="size"
    :height="size"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    :stroke-width="strokeWidth"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
    v-html="shape"
  />
</template>
