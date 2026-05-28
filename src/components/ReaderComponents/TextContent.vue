<script setup lang="ts">
interface Props {
  enablePagination: boolean;
  currentPage: number;
  linesPerPage: number;
  currentLineIndex: number; // 当前朗读位置（也是高亮位置）
  lines: string[];
  fontSize: number;
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'line-click', index: number): void;
  (e: 'line-dblclick', index: number): void;
}>();

// 获取当前页的行
const getCurrentPageLines = () => {
  if (!props.enablePagination) {
    return props.lines;
  }
  const start = props.currentPage * props.linesPerPage;
  const end = Math.min(start + props.linesPerPage, props.lines.length);
  return props.lines.slice(start, end);
};

// 滚动模式下显示的行范围
const getScrollModeLines = () => {
  const start = Math.max(0, props.currentLineIndex - 2);
  const end = Math.min(props.lines.length, props.currentLineIndex + 3);
  return props.lines.slice(start, end);
};

const handleLineClick = (relativeIndex: number) => {
  let absoluteIndex: number;
  if (props.enablePagination) {
    absoluteIndex = props.currentPage * props.linesPerPage + relativeIndex;
  } else {
    absoluteIndex = props.currentLineIndex - 2 + relativeIndex;
  }
  emit('line-click', absoluteIndex);
};

const handleLineDoubleClick = (relativeIndex: number) => {
  let absoluteIndex: number;
  if (props.enablePagination) {
    absoluteIndex = props.currentPage * props.linesPerPage + relativeIndex;
  } else {
    absoluteIndex = props.currentLineIndex - 2 + relativeIndex;
  }
  emit('line-dblclick', absoluteIndex);
};
</script>

<template>
  <div class="text-container">
    <!-- 分页模式 -->
    <template v-if="enablePagination">
      <div
        v-for="(line, index) in getCurrentPageLines()"
        :key="currentPage * linesPerPage + index"
        :class="[
          'text-line',
          {
            active: currentLineIndex === (currentPage * linesPerPage + index),
          },
        ]"
        :style="{ fontSize: `${fontSize}px` }"
        @click="handleLineClick(index)"
        @dblclick="handleLineDoubleClick(index)"
      >
        {{ line }}
      </div>
    </template>

    <!-- 滚动模式 -->
    <template v-else>
      <div
        v-for="(line, index) in getScrollModeLines()"
        :key="currentLineIndex - 2 + index"
        :class="[
          'text-line',
          {
            active: currentLineIndex === (currentLineIndex - 2 + index),
          },
        ]"
        :style="{ fontSize: `${fontSize}px` }"
        @click="handleLineClick(index)"
        @dblclick="handleLineDoubleClick(index)"
      >
        {{ line }}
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
  font-family: "Microsoft YaHei", "PingFang SC", sans-serif;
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
