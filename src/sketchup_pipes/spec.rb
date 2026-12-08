# Licensed under MIT; see LICENSE.md.

module SketchupPipes
  class PipeSpec
    attr_reader :material, :designation, :standard_reference, :outer_diameter,
                :wall_thickness

    def initialize(material, designation, standard_reference, outer_diameter, wall_thickness)
      @material = material.to_s.strip
      @designation = designation.to_s.strip
      @standard_reference = standard_reference.to_s.strip
      @outer_diameter = parse_length(outer_diameter)
      @wall_thickness = parse_length(wall_thickness)
      validate
    end

    # Determines whether two pipe specs can share a connector.
    #
    # @param other [PipeSpec] The spec at the opposite connector.
    # @return [Boolean] Whether the material and dimensions match.
    def snap_compatible?(other)
      material.casecmp?(other.material) &&
        (outer_diameter - other.outer_diameter).abs <= 0.01.mm.to_f &&
        (wall_thickness - other.wall_thickness).abs <= 0.01.mm.to_f
    end

    private

    def parse_length(value)
      raise ArgumentError, 'Pipe dimensions must be entered as lengths (for example 50 mm).' if value.to_s.strip.empty?

      length = value.is_a?(Length) ? value : value.to_s.to_l
      length.to_f
    end

    def validate
      raise ArgumentError, 'Material is required.' if material.empty?
      raise ArgumentError, 'Pipe designation is required.' if designation.empty?
      raise ArgumentError, 'Standard reference is required. Use "User-defined / unverified" when unknown.' if standard_reference.empty?
      raise ArgumentError, 'Outside diameter must be greater than zero.' unless outer_diameter.positive?
      raise ArgumentError, 'Wall thickness must be greater than zero.' unless wall_thickness.positive?
      raise ArgumentError, 'Wall thickness must be less than half the outside diameter.' if wall_thickness * 2 >= outer_diameter
    end
  end
end
