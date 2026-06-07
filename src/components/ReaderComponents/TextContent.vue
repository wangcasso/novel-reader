<script setup lang="ts">
import { ref, computed, watch, onMounted, onUnmounted } from 'vue';

interface Props {
  enablePagination: boolean;
  currentPage: number;
  linesPerPage: number;
  currentLineIndex: number;
  lines: string[];
  fontSize: number;
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'line-click', index: number): void;
  (e: 'line-dblclick', index: number): void;
}>();

const contentRef = ref<HTMLDivElement | null>(null);
const displayLines = ref<string[]>([]);
const lineToParagraphMap = ref<number[]>([]);
const charWidthCache = ref<Record<string, number>>({});

const getCharWidth = (char: string, container: HTMLElement): number => {
  if (charWidthCache.value[char] !== undefined) {
    return charWidthCache.value[char];
  }

  const testSpan = document.createElement('span');
  testSpan.style.visibility = 'hidden';
  testSpan.style.position = 'absolute';
  testSpan.style.fontSize = `${props.fontSize}px`;
  testSpan.style.fontFamily = 'Microsoft YaHei, PingFang SC, sans-serif';
  testSpan.textContent = char;
  container.appendChild(testSpan);
  
  const width = testSpan.offsetWidth;
  container.removeChild(testSpan);
  
  charWidthCache.value[char] = width;
  return width;
};

const calculateDisplayLines = () => {
  const container = contentRef.value;
  if (!container || props.lines.length === 0) {
    displayLines.value = [];
    lineToParagraphMap.value = [];
    return;
  }
  
  const containerWidth = container.clientWidth - 60;
  if (containerWidth <= 0) {
    displayLines.value = [...props.lines];
    lineToParagraphMap.value = props.lines.map((_, i) => i);
    return;
  }
  
  const result: string[] = [];
  const map: number[] = [];
  
  for (let paragraphIndex = 0; paragraphIndex < props.lines.length; paragraphIndex++) {
    const line = props.lines[paragraphIndex] || '';
    
    if (!line.trim()) {
      result.push('');
      map.push(paragraphIndex);
      continue;
    }
    
    const chars = line.split('');
    let currentLine = '';
    let currentWidth = 0;
    
    for (const char of chars) {
      const charWidth = getCharWidth(char, container);
      
      if (currentWidth + charWidth > containerWidth && currentLine) {
        result.push(currentLine);
        map.push(paragraphIndex);
        currentLine = char;
        currentWidth = charWidth;
      } else {
        currentLine += char;
        currentWidth += charWidth;
      }
    }
    
    if (currentLine) {
      result.push(currentLine);
      map.push(paragraphIndex);
    }
  }
  
  displayLines.value = result;
  lineToParagraphMap.value = map;
};

const getCurrentPageDisplayLines = computed(() => {
  if (!props.enablePagination) {
    return displayLines.value;
  }
  
  const start = props.currentPage * props.linesPerPage;
  const end = Math.min(start + props.linesPerPage, displayLines.value.length);
  
  return displayLines.value.slice(start, end);
});

const totalPages = computed(() => {
  if (!props.enablePagination) return 1;
  return Math.max(1, Math.ceil(displayLines.value.length / props.linesPerPage));
});

const isLineActive = (displayLineIndex: number): boolean => {
  if (!props.enablePagination) {
    return false;
  }
  
  const globalDisplayIndex = props.currentPage * props.linesPerPage + displayLineIndex;
  const paragraphIndex = lineToParagraphMap.value[globalDisplayIndex];
  
  return paragraphIndex === props.currentLineIndex;
};

const handleLineClick = (displayLineIndex: number) => {
  let paragraphIndex: number;
  
  if (props.enablePagination) {
    const globalDisplayIndex = props.currentPage * props.linesPerPage + displayLineIndex;
    paragraphIndex = lineToParagraphMap.value[globalDisplayIndex] ?? 0;
  } else {
    paragraphIndex = lineToParagraphMap.value[displayLineIndex] ?? 0;
  }
  
  emit('line-click', paragraphIndex);
};

const handleLineDoubleClick = (displayLineIndex: number) => {
  let paragraphIndex: number;
  
  if (props.enablePagination) {
    const globalDisplayIndex = props.currentPage * props.linesPerPage + displayLineIndex;
    paragraphIndex = lineToParagraphMap.value[globalDisplayIndex] ?? 0;
  } else {
    paragraphIndex = lineToParagraphMap.value[displayLineIndex] ?? 0;
  }
  
  emit('line-dblclick', paragraphIndex);
};

const handleResize = () => {
  charWidthCache.value = {};
  calculateDisplayLines();
};

watch(() => props.lines, () => {
  calculateDisplayLines();
}, { immediate: true });

watch(() => props.fontSize, () => {
  charWidthCache.value = {};
  calculateDisplayLines();
});

watch(() => props.linesPerPage, () => {
  calculateDisplayLines();
});

onMounted(() => {
  calculateDisplayLines();
  window.addEventListener('resize', handleResize);
});

onUnmounted(() => {
  window.removeEventListener('resize', handleResize);
});

defineExpose({
  calculateDisplayLines,
  totalPages,
  lineToParagraphMap
});
</script>

<template>
  <div ref="contentRef" class="text-container">
    <template v-if="enablePagination">
      <div
        v-for="(line, index) in getCurrentPageDisplayLines"
        :key="currentPage * linesPerPage + index"
        :class="[
          'text-line',
          {
            active: isLineActive(index),
          },
        ]"
        :style="{ fontSize: `${fontSize}px` }"
        @click="handleLineClick(index)"
        @dblclick="handleLineDoubleClick(index)"
      >
        {{ line || ' ' }}
      </div>
    </template>

    <template v-else>
      <div
        v-for="(line, index) in displayLines"
        :key="index"
        :class="[
          'text-line',
          {
            active: lineToParagraphMap[index] === currentLineIndex,
          },
        ]"
        :style="{ fontSize: `${fontSize}px` }"
        @click="handleLineClick(index)"
        @dblclick="handleLineDoubleClick(index)"
      >
        {{ line || ' ' }}
      </div>
    </template>
  </div>
</template>

<style scoped>
.text-container {
  min-height: 75vh;
  max-height: 80vh;
  padding: 1.5rem;
  background: #fafafa;
  border-radius: 12px;
  line-height: 2.0;
  width: 100%;
  max-width: 100%;
  overflow-wrap: break-word;
  word-break: break-all;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
}

.text-line {
  padding: 0.75rem 0;
  color: #555;
  cursor: pointer;
  transition: all 0.3s;
  border-left: 3px solid transparent;
  padding-left: 1.5rem;
  font-family: 'Microsoft YaHei', 'PingFang SC', sans-serif;
}

.text-line:hover {
  background: #f0f0f0;
  color: #333;
}

.text-line.active {
  background: linear-gradient(90deg, rgba(102, 126, 234, 0.1), transparent);
  color: #333;
  font-weight: 600;
  border-left-color: #667eea;
}
</style>