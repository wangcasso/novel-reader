<script setup lang="ts">
interface Props {
  currentLineIndex: number;
  totalLines: number;
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'progress-change', event: Event): void;
}>();

const handleInput = (event: Event) => {
  emit('progress-change', event);
};
</script>

<template>
  <div class="progress-bar-container">
    <input
      type="range"
      :min="0"
      :max="totalLines - 1"
      :value="currentLineIndex"
      @input="handleInput"
      class="progress-slider"
    />
  </div>
</template>

<style scoped>
.progress-bar-container {
  padding: 0 1rem;
}

.progress-slider {
  width: 100%;
  height: 4px;
  -webkit-appearance: none;
  appearance: none;
  background: #e0e0e0;
  border-radius: 2px;
  outline: none;
}

.progress-slider::-webkit-slider-thumb {
  -webkit-appearance: none;
  appearance: none;
  width: 16px;
  height: 16px;
  background: #667eea;
  border-radius: 50%;
  cursor: pointer;
  transition: background 0.3s;
}

.progress-slider::-webkit-slider-thumb:hover {
  background: #764ba2;
}
</style>
