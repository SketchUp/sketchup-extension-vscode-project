# Licensed under MIT; see LICENSE.md.

require 'json'

module SketchupPipes
  module SnapIndex
    SNAP_TOLERANCE = 25.mm
    ALIGNMENT_DOT = 0.99

    module_function

    # Finds the nearest compatible connector within the snap tolerance.
    #
    # @param model [Sketchup::Model] Model containing pipe groups.
    # @param point [Geom::Point3d] Cursor or projected endpoint.
    # @param spec [PipeSpec] Spec to match against existing connectors.
    # @param direction [Geom::Vector3d, nil] New pipe direction, when known.
    # @param tolerance [Length] Maximum snap distance.
    # @return [Hash{Symbol => Object}, nil] Connector data or nil when unmatched.
    def nearest(model, point, spec, direction = nil, tolerance = SNAP_TOLERANCE)
      ports = model.entities.grep(Sketchup::Group).flat_map do |group|
        next [] unless compatible_group?(group, spec)

        JSON.parse(group.get_attribute(Geometry::DICTIONARY, Geometry::CONNECTORS_KEY, '[]')).map do |connector|
          local_point = Geom::Point3d.new(connector.fetch('position'))
          local_axis = Geom::Vector3d.new(connector.fetch('axis'))
          world_axis = group.transformation * local_axis
          world_axis.normalize!
          {
            group: group,
            point: group.transformation * local_point,
            axis: world_axis
          }
        end
      end

      ports.select! { |port| direction.nil? || port[:axis].dot(direction) <= -ALIGNMENT_DOT }
      ports.select { |port| port[:point].distance(point) <= tolerance }
           .min_by { |port| port[:point].distance(point) }
    end

    def compatible_group?(group, spec)
      return false unless group.get_attribute(Geometry::DICTIONARY, 'part_type')

      PipeSpec.new(
        group.get_attribute(Geometry::DICTIONARY, 'material'),
        group.get_attribute(Geometry::DICTIONARY, 'designation'),
        group.get_attribute(Geometry::DICTIONARY, 'standard_reference'),
        Length.new(group.get_attribute(Geometry::DICTIONARY, 'outer_diameter')),
        Length.new(group.get_attribute(Geometry::DICTIONARY, 'wall_thickness'))
      ).snap_compatible?(spec)
    end
    private_class_method :compatible_group?
  end
end
