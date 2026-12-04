#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <mach/mach.h>
#include <mach/mach_host.h>
#include <mach/vm_statistics.h>
#include <sys/sysctl.h>
#include <stdbool.h>
#include <time.h>

#define MAX_TOPPROC_LEN 20

static const char TOPPROC[] = { "/bin/ps -Aceo pid,pcpu,comm -r" };

struct cpu {
  host_t host;
  mach_msg_type_number_t count;
  host_cpu_load_info_data_t load;
  host_cpu_load_info_data_t prev_load;
  bool has_prev_load;

  char command[512];
};

static inline void cpu_init(struct cpu* cpu) {
  cpu->host = mach_host_self();
  cpu->count = HOST_CPU_LOAD_INFO_COUNT;
  cpu->has_prev_load = false;
  snprintf(cpu->command, 100, "");
}

static inline double mem_used_perc(void) {
  uint64_t memsize = 0;
  size_t len = sizeof(memsize);
  if (sysctlbyname("hw.memsize", &memsize, &len, NULL, 0) != 0 || memsize == 0) return -1;

  vm_size_t page_size = 0;
  if (host_page_size(mach_host_self(), &page_size) != KERN_SUCCESS || page_size == 0) return -1;

  vm_statistics64_data_t vm;
  mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
  if (host_statistics64(mach_host_self(), HOST_VM_INFO64, (host_info64_t)&vm, &count) != KERN_SUCCESS) return -1;

  // Same figure Activity Monitor / top report as "used": everything not free
  uint64_t free_bytes = ((uint64_t)vm.free_count + (uint64_t)vm.speculative_count) * page_size;
  if (free_bytes > memsize) free_bytes = memsize;
  return 100.0 * (double)(memsize - free_bytes) / (double)memsize;
}

static inline double swap_used_gb(void) {
  struct xsw_usage xsw;
  size_t len = sizeof(xsw);
  if (sysctlbyname("vm.swapusage", &xsw, &len, NULL, 0) != 0) return -1;
  return (double)xsw.xsu_used / (1024.0 * 1024.0 * 1024.0);
}

static inline void cpu_update(struct cpu* cpu) {
  kern_return_t error = host_statistics(cpu->host,
                                        HOST_CPU_LOAD_INFO,
                                        (host_info_t)&cpu->load,
                                        &cpu->count                );

  if (error != KERN_SUCCESS) {
    printf("Error: Could not read cpu host statistics.\n");
    return;
  }

  if (cpu->has_prev_load) {
    uint32_t delta_user = cpu->load.cpu_ticks[CPU_STATE_USER]
                          - cpu->prev_load.cpu_ticks[CPU_STATE_USER];

    uint32_t delta_system = cpu->load.cpu_ticks[CPU_STATE_SYSTEM]
                            - cpu->prev_load.cpu_ticks[CPU_STATE_SYSTEM];

    uint32_t delta_idle = cpu->load.cpu_ticks[CPU_STATE_IDLE]
                          - cpu->prev_load.cpu_ticks[CPU_STATE_IDLE];

    double user_perc = (double)delta_user / (double)(delta_system
                                                     + delta_user
                                                     + delta_idle);

    double sys_perc = (double)delta_system / (double)(delta_system
                                                      + delta_user
                                                      + delta_idle);

    double total_perc = user_perc + sys_perc;

    FILE* file;
    char line[1024];

    file = popen(TOPPROC, "r");
    if (!file) {
      printf("Error: TOPPROC command errored out...\n" );
      return;
    }

    fgets(line, sizeof(line), file);
    fgets(line, sizeof(line), file);

    // "<pid> <pcpu> <comm>": ps pcpu is a lifetime average, not an instant
    // reading, so showing it next to the live total CPU% contradicts itself.
    char comm[64] = "";
    if (sscanf(line, "%*d %*f %63[^\n]", comm) != 1) comm[0] = '\0';

    // "Google Chrome Helper (Renderer)" -> "Google Chrome": the helper suffix
    // only eats label width without telling you which app is busy
    char* cut;
    if ((cut = strstr(comm, " ("))) *cut = '\0';
    if ((cut = strstr(comm, " Helper"))) *cut = '\0';

    // Some processes report a bundle id as comm (com.apple.Virtualization.VirtualMachine)
    if (strncmp(comm, "com.", 4) == 0) {
      char* last = strrchr(comm, '.');
      if (last && last[1]) memmove(comm, last + 1, strlen(last + 1) + 1);
    }

    char topproc[MAX_TOPPROC_LEN + 1];
    snprintf(topproc, sizeof(topproc), "%s", comm);

    pclose(file);

    char color[16];
    if (total_perc >= .7) {
      snprintf(color, 16, "%s", getenv("RED"));
    } else if (total_perc >= .3) {
      snprintf(color, 16, "%s", getenv("ORANGE"));
    } else if (total_perc >= .1) {
      snprintf(color, 16, "%s", getenv("YELLOW"));
    } else {
      snprintf(color, 16, "%s", getenv("LABEL_COLOR"));
    }

    double mem_perc = mem_used_perc();
    double swap_gb = swap_used_gb();

    char swap_label[16] = "";
    if (swap_gb >= 10) snprintf(swap_label, sizeof(swap_label), "%.0fG", swap_gb);
    else snprintf(swap_label, sizeof(swap_label), "%.1fG", swap_gb);

    const char* mem_color = getenv("LABEL_COLOR");
    if (mem_perc >= 98) mem_color = getenv("RED");
    else if (mem_perc >= 92) mem_color = getenv("ORANGE");
    else if (mem_perc >= 82) mem_color = getenv("YELLOW");

    const char* swap_color = getenv("LABEL_COLOR");
    if (swap_gb >= 8) swap_color = getenv("RED");
    else if (swap_gb >= 2) swap_color = getenv("ORANGE");
    else if (swap_gb >= 0.25) swap_color = getenv("YELLOW");

    int n = snprintf(cpu->command, sizeof(cpu->command),
                     "--push cpu.graph %.3f "
                     "--set cpu.percent label=%.0f%% label.color=%s "
                     "--set cpu.top label='%s' "
                     "--set mem label=%.0f%% label.color=%s ",
                     total_perc,
                     total_perc * 100.0, color,
                     topproc,
                     mem_perc, mem_color);

    if (n < 0) return;
    if (n >= (int)sizeof(cpu->command)) n = (int)sizeof(cpu->command) - 1;

    // Swap only earns bar space once it is actually being used
    if (swap_gb >= 0.25) {
      snprintf(cpu->command + n, sizeof(cpu->command) - n,
               "--set swap label=%s label.color=%s drawing=on", swap_label, swap_color);
    } else {
      snprintf(cpu->command + n, sizeof(cpu->command) - n, "--set swap drawing=off");
    }
  }
  else {
    snprintf(cpu->command, 100, "");
  }

  cpu->prev_load = cpu->load;
  cpu->has_prev_load = true;
}
