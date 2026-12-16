package com.example.exeed.data

import com.example.exeed.model.VehicleStatus
import com.example.exeed.model.VehicleSummary

/**
 * Boundary between the UI and any vehicle data source.
 *
 * v0.1 ships only [MockVehicleProvider]. A read-only EXEED cloud implementation
 * will implement the same contract without changing the screen layer.
 */
interface VehicleProvider {
    val name: String

    fun listVehicles(): List<VehicleSummary>

    fun getStatus(vehicleId: String): VehicleStatus
}
