
// ==========================================
// NEXORA TECHNOLOGIES
// Website JavaScript
// ==========================================


// MOBILE NAVIGATION

const menuToggle = document.getElementById("menuToggle");
const mainNav = document.getElementById("mainNav");

if (menuToggle && mainNav) {

    menuToggle.addEventListener("click", () => {

        const isOpen = mainNav.classList.toggle("active");

        menuToggle.setAttribute(
            "aria-expanded",
            String(isOpen)
        );

    });

}


// ==========================================
// SERVER UPTIME FORMATTER
// ==========================================

function formatUptime(totalSeconds) {

    const seconds = Math.max(0, Math.floor(totalSeconds));

    const days = Math.floor(seconds / 86400);

    const hours = Math.floor((seconds % 86400) / 3600);

    const minutes = Math.floor((seconds % 3600) / 60);

    return `${days}d ${hours}h ${minutes}m`;
}


// ==========================================
// UPDATE PROGRESS BARS
// ==========================================

function updateMetric(valueId, barId, value) {

    const valueElement = document.getElementById(valueId);

    const barElement = document.getElementById(barId);

    if (!valueElement || !barElement) {
        return;
    }

    const safeValue = Math.max(
        0,
        Math.min(100, Number(value) || 0)
    );

    valueElement.textContent = `${safeValue.toFixed(1)}%`;

    barElement.style.width = `${safeValue}%`;
}


// ==========================================
// SYSTEM STATUS DISPLAY
// ==========================================

function updateSystemStatus(isHealthy) {

    const statusText = document.getElementById("systemStatus");

    const statusDot = document.getElementById("statusDot");

    if (!statusText || !statusDot) {
        return;
    }

    statusText.textContent = isHealthy
        ? "System Online"
        : "System Unavailable";

    statusDot.classList.toggle("offline", !isHealthy);
}


// ==========================================
// FETCH SYSTEM INFORMATION
// ==========================================

async function fetchSystemInformation() {

    try {

        const response = await fetch("/api/system", {
            cache: "no-store"
        });

        if (!response.ok) {
            throw new Error("Unable to retrieve system information");
        }

        const data = await response.json();

// ==========================================
// RESOURCE THRESHOLD ALERTS
// ==========================================

const resourceAlert = document.getElementById("resourceAlert");

if (resourceAlert) {

    const warnings = Array.isArray(data.resource_warnings)
        ? data.resource_warnings
        : [];

    if (warnings.length > 0) {

        resourceAlert.textContent =
            "Resource warnings: " + warnings.join("; ");

        resourceAlert.classList.add("warning");

    } else {

        resourceAlert.textContent =
            "All server resources are within configured thresholds.";

        resourceAlert.classList.remove("warning");

    }

}

        updateMetric("cpuValue", "cpuBar", data.cpu_percent);

        updateMetric(
            "memoryValue",
            "memoryBar",
            data.memory_percent
        );

        updateMetric(
            "diskValue",
            "diskBar",
            data.disk_percent
        );

        const osElement = document.getElementById("osValue");

        const uptimeElement = document.getElementById("uptimeValue");

        const updatedElement = document.getElementById("lastUpdated");

	const hostnameElement =
            document.getElementById("hostnameValue");

	const pythonVersionElement =
	    document.getElementById("pythonVersionValue");

	const cpuCoresElement =
	    document.getElementById("cpuCoresValue");

        if (osElement) {
            osElement.textContent = data.platform;
        }

	if (hostnameElement) {
	    hostnameElement.textContent = data.hostname;
	}

	if (pythonVersionElement) {
	    pythonVersionElement.textContent = data.python_version;
	}

	if (cpuCoresElement) {
	    cpuCoresElement.textContent = data.logical_cpu_count;
	}

        if (uptimeElement) {
            uptimeElement.textContent = formatUptime(
                data.uptime_seconds
            );
        }

        if (updatedElement) {

            updatedElement.textContent =
                "Last updated: " +
                new Date(data.timestamp).toLocaleTimeString();

        }

        await fetchHealthStatus();

    } catch (error) {

        console.error("System monitoring error:", error);

        updateSystemStatus(false);

        const updatedElement = document.getElementById("lastUpdated");

        if (updatedElement) {
            updatedElement.textContent =
                "Unable to retrieve system information.";
        }

    }

}


// ==========================================
// APPLICATION HEALTH CHECK
// ==========================================

async function fetchHealthStatus() {

    const badge = document.getElementById("healthBadge");

    const message = document.getElementById("healthMessage");

    try {

        const response = await fetch("/health", {
            cache: "no-store"
        });

        if (!response.ok) {
            throw new Error("Health check failed");
        }

        const data = await response.json();

        updateSystemStatus(true);

        if (badge) {

            badge.textContent = "HEALTHY";

            badge.classList.remove("error");

        }

        if (message) {

            message.textContent =
                `${data.application} is responding successfully.`;

        }

    } catch (error) {

        console.error("Health check error:", error);

        updateSystemStatus(false);

        if (badge) {

            badge.textContent = "UNAVAILABLE";

            badge.classList.add("error");

        }

        if (message) {

            message.textContent =
                "The application health endpoint could not be reached.";

        }

    }

}


// ==========================================
// DASHBOARD REFRESH BUTTON
// ==========================================

const refreshButton = document.getElementById("refreshButton");

if (refreshButton) {

    refreshButton.addEventListener("click", () => {

        fetchSystemInformation();

    });

}


// ==========================================
// AUTOMATIC DASHBOARD REFRESH
// ==========================================

const dashboardExists = document.getElementById("cpuValue");

if (dashboardExists) {

    fetchSystemInformation();

    setInterval(fetchSystemInformation, 5000);

}
